# 🚀 CloudPeak AWS Infrastructure Bootstrapper  

This project automates the provisioning of AWS resources using *Bash scripting, **functions, and **arrays*, following DevOps best practices. The script (bootstrap.sh) creates and manages multiple AWS resources in a single automated workflow.  


## 📌 Key Features  

- *Infrastructure as Code (IaC)*: Declarative resource creation with AWS CLI.  
- *Reusable Functions*: Each resource type (EC2, S3, IAM, etc.) is managed by modular functions.  
- *Use of Arrays*:  
  - Creates *multiple EC2 instances* from an array.  
  - Creates *multiple IAM users* and *IAM roles* from arrays.  
- *Security Best Practices*: Security group with SSH (22) and HTTP (80) inbound rules, private key handling with chmod 400.  
- *Idempotent Execution*: Can be re-run without breaking existing infrastructure.  


## 🏗 Resources Created  

### EC2 Instances (via Array)  
The script provisions *multiple EC2 instances* using a loop through an array:  

1. *cloudpeak-ec2-01*  
2. *cloudpeak-ec2-02*  

✅ Demonstrates the *array implementation* for launching multiple instances.  


### S3 Buckets (via Array)  
- *cloudpeak-bucket-01*  
- *cloudpeak-bucket-02*  

✅ Created in a loop through the bucket names array.  


### Security Group  
- *cloudpeak-sg*  
  - SSH (22) open to 0.0.0.0/0  
  - HTTP (80) open to 0.0.0.0/0  


### IAM Users (via Array)  
- *cloudpeak-user-01*  
- *cloudpeak-user-02*  

✅ Demonstrates *array-driven IAM user creation*.  


### IAM Roles (via Array)  
- *cloudpeak-role-01* (trusted entity = EC2 service)  

✅ IAM roles are also created using *arrays*, making the script scalable for multiple roles.  




## 🛠 Usage  

```bash
# Make script executable
chmod +x bootstrap.sh

# Create infrastructure
./bootstrap.sh create
```

## Below are screenshots of workflow:
![bootstrap-script](./img/01_bootstrap.png)
![bootstrap-script](./img/02_bootstrap.png)
![bootstrap-script](./img/03_bootstrap.png)
![bootstrap-script](./img/04_bootstrap.png)
![bootstrap-script-output](./img/05_output_bootstrap.png)
![bootstrap-script-output](./img/06_output_bootstrap.png)
![aws-console-s3-created](./img/07_aws_console_s3_bukcets.png)
![s3-properties-bucket-01](./img/08_aws_console_s3_properties.png)
![s3-permission-bucket-01](./img/09_aws_console_s3_permission.png)
![s3-properties-bucket-02](./img/10_aws_console_s3_properties.png)
![s3-permission-bucket-02](./img/11_aws_console_s3_permission.png)
![aws-sg-inbound](./img/12_aws_SG_inbound.png)
![aws-sg-outbound](./img/13_aws_SG_outbound.png)
![aws-ec2-instances-launched](./img/14_aws_ec2_launched.png)
![aws-ec2-keypair](./img/15_aws_ec2_cloudpeak_01_Keypair.png)
![aws-ec2-keypair](./img/16_aws_ec2_cloudpeak_02_Keypair.png)
![updated](./img/17_aws_ec2_updated_successfully_cloudpeak_01.png)
![aws-cli](./img/18_aws_cli_cloudpeak_01_keypair_ssh.png)
![updated](./img/19_aws_ec2_updated_successfully_cloudpeak_02.png)
![aws-cli](./img/20_aws_cli_cloudpeak_02_keypair_ssh.png)
![iam-role-created](./img/21_IAM_ROLE.png)
![trust-relationships](./img/22_IAM_ROLE_TRUST_RELATIONSHIPS.png)
![iam-users-created](./img/23_IAM_USERS.png)
