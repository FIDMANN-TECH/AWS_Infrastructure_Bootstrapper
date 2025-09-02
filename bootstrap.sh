#!/usr/bin/env bash
# =============================================
# AWS Infrastructure Bootstrap Script - CloudPeak
# Author: You
# Purpose: Launch multiple EC2 + S3 + IAM infra with automatic keypair, tagging, and cleanup
# Requires: bash 4+, awscli v2
# =============================================

set -Eeuo pipefail
IFS=$'\n\t'

# ---------------- Global Variables ----------------
AWS_REGION="${AWS_REGION:-us-east-1}"
PROFILE="${AWS_PROFILE:-default}"
INSTANCE_TYPE="t2.micro"
SECURITY_GROUP_NAME="cloudpeak-sg"
KEY_NAME="cloudpeak-key"

# Arrays for multiple resources
BUCKETS=("cloudpeak-bucket-01" "cloudpeak-bucket-02")
EC2_INSTANCES=("cloudpeak-ec2-01" "cloudpeak-ec2-02")
IAM_USERS=("cloudpeak-user-01" "cloudpeak-user-02")
IAM_ROLES=("cloudpeak-role-01")

# Track resources
SG_ID=""
INSTANCE_IDS=()
PUBLIC_IPS=()

# ---------------- Utility ----------------
timestamp() { date +%s; }

# ---------------- Key Pair ----------------
create_key_pair() {
    if ! aws ec2 describe-key-pairs --key-names "$KEY_NAME" --profile "$PROFILE" >/dev/null 2>&1; then
        echo "🔑 Creating new key pair: $KEY_NAME"
        aws ec2 create-key-pair --key-name "$KEY_NAME" \
            --query 'KeyMaterial' --output text > "$KEY_NAME.pem"
        chmod 400 "$KEY_NAME.pem"
        echo "✅ Key pair $KEY_NAME created and saved as $KEY_NAME.pem"
    else
        echo "🔑 Key pair $KEY_NAME already exists"
    fi
}

# ---------------- Security Group ----------------
create_security_group() {
    echo "🔐 Creating Security Group..."
    SG_ID=$(aws ec2 create-security-group \
        --group-name "$SECURITY_GROUP_NAME" \
        --description "Security group for CloudPeak EC2 instances" \
        --vpc-id $(aws ec2 describe-vpcs --query "Vpcs[0].VpcId" --output text --profile "$PROFILE") \
        --profile "$PROFILE" \
        --query "GroupId" --output text)
    echo "✅ Security Group created: $SG_ID"

    aws ec2 authorize-security-group-ingress \
        --group-id "$SG_ID" --protocol tcp --port 22 --cidr 0.0.0.0/0 --profile "$PROFILE"
    aws ec2 authorize-security-group-ingress \
        --group-id "$SG_ID" --protocol tcp --port 80 --cidr 0.0.0.0/0 --profile "$PROFILE"
    echo "✅ Inbound rules for SSH and HTTP added"
}

# ---------------- S3 Buckets ----------------
create_s3_buckets() {
    echo "🚀 Creating S3 buckets..."
    for bucket in "${BUCKETS[@]}"; do
        local bucket_name="${bucket}-$RANDOM"
        if [ "$AWS_REGION" = "us-east-1" ]; then
            aws s3api create-bucket \
                --bucket "$bucket_name" \
                --region "$AWS_REGION" \
                --profile "$PROFILE"
        else
            aws s3api create-bucket \
                --bucket "$bucket_name" \
                --region "$AWS_REGION" \
                --create-bucket-configuration LocationConstraint="$AWS_REGION" \
                --profile "$PROFILE"
        fi
        echo "✅ Bucket created: $bucket_name"
    done
}

# ---------------- EC2 Instances ----------------
launch_ec2_instances() {
    create_key_pair
    echo "💻 Launching EC2 instances..."
    for instance_name in "${EC2_INSTANCES[@]}"; do
        INSTANCE_ID=$(aws ec2 run-instances \
            --image-id "ami-0c94855ba95c71c99" \
            --instance-type "$INSTANCE_TYPE" \
            --key-name "$KEY_NAME" \
            --security-groups "$SECURITY_GROUP_NAME" \
            --tag-specifications "ResourceType=instance,Tags=[{Key=Name,Value=$instance_name}]" \
            --query 'Instances[0].InstanceId' \
            --output text \
            --profile "$PROFILE")
        echo "✅ EC2 instance launched: $INSTANCE_ID"

        aws ec2 wait instance-running --instance-ids "$INSTANCE_ID" --profile "$PROFILE"

        PUBLIC_IP=$(aws ec2 describe-instances --instance-ids "$INSTANCE_ID" \
            --query 'Reservations[0].Instances[0].PublicIpAddress' \
            --output text --profile "$PROFILE")
        echo "✅ Public IP: $PUBLIC_IP"

        INSTANCE_IDS+=("$INSTANCE_ID")
        PUBLIC_IPS+=("$PUBLIC_IP")
    done
}

# ---------------- IAM Users & Roles ----------------
create_iam_resources() {
    echo "👤 Creating IAM Users..."
    for user in "${IAM_USERS[@]}"; do
        if ! aws iam get-user --user-name "$user" --profile "$PROFILE" >/dev/null 2>&1; then
            aws iam create-user --user-name "$user" --profile "$PROFILE"
            echo "✅ IAM user created: $user"
        else
            echo "ℹ IAM user $user already exists"
        fi
    done

    echo "🛡 Creating IAM Roles..."
    for role in "${IAM_ROLES[@]}"; do
        if ! aws iam get-role --role-name "$role" --profile "$PROFILE" >/dev/null 2>&1; then
            aws iam create-role --role-name "$role" \
                --assume-role-policy-document '{"Version":"2012-10-17","Statement":[{"Effect":"Allow","Principal":{"Service":"ec2.amazonaws.com"},"Action":"sts:AssumeRole"}]}' \
                --profile "$PROFILE"
            echo "✅ IAM role created: $role"
        else
            echo "ℹ IAM role $role already exists"
        fi
    done
}

# ---------------- Resource Summary ----------------
print_summary() {
    echo
    echo "========== 🚀 CloudPeak Infra Summary =========="
    for i in "${!INSTANCE_IDS[@]}"; do
        echo "EC2 Instance : ${INSTANCE_IDS[$i]}"
        echo "   ➡ Name   : ${EC2_INSTANCES[$i]}"
        echo "   ➡ Public : ${PUBLIC_IPS[$i]}"
        echo "   ➡ SSH    : ssh -i \"$KEY_NAME.pem\" ubuntu@${PUBLIC_IPS[$i]}"
    done
    echo
    echo "SecurityGroup: $SG_ID ($SECURITY_GROUP_NAME)"
    echo "Key Pair     : $KEY_NAME (file: $KEY_NAME.pem)"
    echo "S3 Buckets   : ${BUCKETS[*]}"
    echo "IAM Users    : ${IAM_USERS[*]}"
    echo "IAM Roles    : ${IAM_ROLES[*]}"
    echo "==============================================="
}

# ---------------- Main ----------------
case "${1:-}" in
    create)
        create_s3_buckets
        create_security_group
        launch_ec2_instances
        create_iam_resources
        print_summary
        ;;
    destroy)
        echo "🗑 Cleaning up resources..."
        for id in "${INSTANCE_IDS[@]}"; do
            aws ec2 terminate-instances --instance-ids "$id" --profile "$PROFILE" || true
        done
        [[ -n "$SG_ID" ]] && aws ec2 delete-security-group --group-id "$SG_ID" --profile "$PROFILE" || true
        [[ -f "$KEY_NAME.pem" ]] && rm -f "$KEY_NAME.pem"
        echo "⚠ Manual deletion needed for S3 buckets, IAM users, and IAM roles"
        ;;
    *)
        echo "Usage: $0 {create|destroy}"
        ;;
esac