
# 📋 Project Goal

Deploy a **production-style AWS infrastructure** using Terraform.



```text
Internet
    │
Application Load Balancer
    │
EC2 Auto Scaling (2 instances)
    │
RDS MySQL
    │
Private Subnets
    │
VPC
```

managed entirely by Terraform.

---

# 📅 Project Roadmap

| Phase | Topic            | Terraform Concepts            |
| ----- | ---------------- | ----------------------------- |
| 1     | Project Setup    | Providers, Variables, Backend |
| 2     | VPC              | Resources, Outputs            |
| 3     | Subnets          | Variables, Functions          |
| 4     | Internet Gateway | Dependencies                  |
| 5     | NAT Gateway      | Elastic IP, Routing           |
| 6     | Route Tables     | Associations                  |
| 7     | Security Groups  | Dynamic blocks                |
| 8     | EC2              | Data Sources, User Data       |
| 9     | ALB              | Target Groups, Listeners      |
| 10    | RDS              | Sensitive Variables           |
| 11    | S3               | Lifecycle                     |
| 12    | IAM              | jsonencode(), Policies        |
| 13    | Modules          | Root vs Child                 |
| 14    | Workspaces       | Dev/QA/Prod                   |
| 15    | HCP Terraform    | Remote Runs                   |

---

# 📂 Final GitHub Repository

By the end, your repository will look like this:

```text
terraform-aws-production-infrastructure/

├── backend/
│
├── environments/
│   ├── dev/
│   ├── qa/
│   └── prod/
│
├── modules/
│   ├── network/
│   ├── security/
│   ├── ec2/
│   ├── alb/
│   ├── rds/
│   ├── s3/
│   └── iam/
│
├── scripts/
│
├── docs/
│
├── README.md
│
└── .gitignore
```

---

# 🚀 First Project Session

 **Phase 1 – Project Setup**

* Installing and verifying Terraform
* Installing and configuring the AWS CLI
* Creating an IAM user (or using an existing one) with least-privilege permissions for the project
* Configuring AWS credentials
* Creating the Git repository
* Creating the initial Terraform project structure
* Writing `versions.tf`
* Writing `providers.tf`
* Running the first `terraform init`

Yes, we can use your **AWS Access Key ID and Secret Access Key** for this learning project.

**Do not paste the keys here, store them in Terraform files, or commit them to Git.** Configure them locally through the AWS CLI. AWS also recommends using IAM credentials rather than root-account access keys. ([AWS Documentation][1])

# Step 1: Open PowerShell

Create the project directory:

```powershell
mkdir terraform-aws-production-infrastructure
cd terraform-aws-production-infrastructure
```

Check your current path:

```powershell
Get-Location
```

---

# Step 2: Verify Terraform

Run:

```powershell
terraform version
```

Expected output will be similar to:

```text
Terraform v1.x.x
on windows_amd64
```

The command displays the installed Terraform version and platform. ([HashiCorp Developer][2])

Also verify that Windows can locate Terraform:

```powershell
Get-Command terraform
```

Expected:

```text
CommandType     Name          Version    Source
-----------     ----          -------    ------
Application     terraform.exe            C:\...\terraform.exe
```

If you get:

```text
terraform is not recognized
```

Terraform is either not installed or its directory is missing from the Windows `PATH`.

---

# Step 3: Verify AWS CLI

Run:

```powershell
aws --version
```

Expected output:

```text
aws-cli/2.x.x Python/3.x Windows/10 exe/AMD64
```

Verify its location:

```powershell
Get-Command aws
```

AWS recommends AWS CLI version 2 for current installations. ([AWS Documentation][3])

---

# Step 4: Configure Your AWS Credentials

Run:

```powershell
aws configure
```

Enter your values when prompted:

```text
AWS Access Key ID [None]: YOUR_ACCESS_KEY
AWS Secret Access Key [None]: YOUR_SECRET_KEY
Default region name [None]: ap-south-1
Default output format [None]: json
```

Use:

```text
ap-south-1
```

for the Mumbai region.

The AWS CLI stores the credentials and default configuration locally. `aws configure` accepts the access key, secret key, default region, and output format. ([AWS Documentation][4])

Your files will normally be stored here:

```text
C:\Users\<your-username>\.aws\credentials
C:\Users\<your-username>\.aws\config
```

Do not upload or commit these files.

---

# Step 5: Check the AWS Configuration

Run:

```powershell
aws configure list
```

Expected format:

```text
      Name                    Value             Type    Location
      ----                    -----             ----    --------
   profile                <not set>             None    None
access_key     ****************ABCD shared-credentials-file
secret_key     ****************WXYZ shared-credentials-file
    region               ap-south-1      config-file
```

AWS masks most of the access key and secret key.

Check only the configured region:

```powershell
aws configure get region
```

Expected:

```text
ap-south-1
```

---

# Step 6: Verify the AWS Identity

Run:

```powershell
aws sts get-caller-identity
```

Expected output:

```json
{
  "UserId": "AIDAEXAMPLE123456789",
  "Account": "123456789012",
  "Arn": "arn:aws:iam::123456789012:user/terraform-user"
}
```

This is the most important AWS credentials test. It tells you which AWS account and IAM identity your CLI is using. ([AWS Documentation][5])

### Possible errors

If you see:

```text
InvalidClientTokenId
```

The access key is invalid, inactive, or incorrectly entered.

If you see:

```text
SignatureDoesNotMatch
```

The secret access key is likely incorrect.

If you see:

```text
ExpiredToken
```

You are using temporary credentials that have expired.

---

# Step 7: Verify Basic AWS Access

Check the current region:

```powershell
aws ec2 describe-regions --query "Regions[?RegionName=='ap-south-1'].RegionName" --output text
```

Expected:

```text
ap-south-1
```

Check whether you can query VPCs:

```powershell
aws ec2 describe-vpcs --region ap-south-1 --query "Vpcs[*].[VpcId,CidrBlock,IsDefault]" --output table
```

Example:

```text
----------------------------------------------
|                DescribeVpcs                |
+----------------------+--------------+-------+
|  vpc-0123456789abcd  | 10.0.0.0/16 | False |
+----------------------+--------------+-------+
```

An empty result is acceptable if the account has no VPCs. An `AccessDenied` result means the IAM user lacks that permission.

---

# Step 8: Use a Named AWS Profile

For safer project separation, create a named profile:

```powershell
aws configure --profile terraform-project
```

Enter:

```text
AWS Access Key ID: YOUR_ACCESS_KEY
AWS Secret Access Key: YOUR_SECRET_KEY
Default region name: ap-south-1
Default output format: json
```

Verify it:

```powershell
aws sts get-caller-identity --profile terraform-project
```

List configured profiles:

```powershell
aws configure list-profiles
```

Expected:

```text
default
terraform-project
```

For this project, using a named profile is better than relying on the default profile.

---

# Step 9: Create the Initial Terraform Files

Create `versions.tf`:

```powershell
'
terraform {
  required_version = ">= 1.12.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}
'
```

Create `providers.tf`:

```powershell
'
provider "aws" {
  region  = "ap-south-1"
  profile = "terraform-project"

  default_tags {
    tags = {
      Project   = "terraform-associate-004"
      ManagedBy = "Terraform"
    }
  }
}
'
```

Create `main.tf` with a read-only data source:

```powershell
'
data "aws_caller_identity" "current" {}

data "aws_region" "current" {}

output "aws_account_id" {
  value = data.aws_caller_identity.current.account_id
}

output "aws_identity_arn" {
  value = data.aws_caller_identity.current.arn
}

output "aws_region" {
  value = data.aws_region.current.name
}
'
```

This configuration **does not create any AWS resources**. It only reads your AWS identity and region.

---

# Step 10: Create `.gitignore`

Run:

```powershell
'
.terraform/
*.tfstate
*.tfstate.*
crash.log
crash.*.log
*.tfplan
.terraform.tfstate.lock.info
*.tfvars
*.tfvars.json
override.tf
override.tf.json
*_override.tf
*_override.tf.json
'
```

Do not place AWS credentials in a `.tfvars` file.

---

# Step 11: Initialize Terraform

Run:

```powershell
terraform init
```

Terraform initializes the working directory, downloads the AWS provider, creates the `.terraform` directory, and generates `.terraform.lock.hcl`. It is safe to run `terraform init` repeatedly. ([HashiCorp Developer][6])

Expected ending:

```text
Terraform has been successfully initialized!
```

Check the created files:

```powershell
Get-ChildItem -Force
```

You should see:

```text
.terraform
.terraform.lock.hcl
.gitignore
main.tf
providers.tf
versions.tf
```

---

# Step 12: Format the Configuration

Run:

```powershell
terraform fmt
```

To verify formatting without modifying files:

```powershell
terraform fmt -check
```

`terraform fmt` rewrites Terraform files into Terraform's standard canonical format. ([HashiCorp Developer][7])

---

# Step 13: Validate the Configuration

Run:

```powershell
terraform validate
```

Expected:

```text
Success! The configuration is valid.
```

This checks the configuration syntax and internal consistency. ([HashiCorp Developer][8])

---

# Step 14: Run a Terraform Plan

Run:

```powershell
terraform plan
```

Because we are only using data sources and outputs, the result should show outputs but no AWS resources being created.

Expected summary:

```text
Changes to Outputs:
  + aws_account_id  = "123456789012"
  + aws_identity_arn = "arn:aws:iam::123456789012:user/terraform-user"
  + aws_region      = "ap-south-1"
```

You should not see:

```text
Plan: 1 to add
```

because nothing is being deployed yet.

---

# Step 15: Apply the Read-Only Verification

Run:

```powershell
terraform apply
```

Review the output and enter:

```text
yes
```

Expected:

```text
Apply complete! Resources: 0 added, 0 changed, 0 destroyed.

Outputs:

aws_account_id = "123456789012"
aws_identity_arn = "arn:aws:iam::123456789012:user/terraform-user"
aws_region = "ap-south-1"
```

`terraform apply` executes the proposed plan. Here, it only evaluates data sources and saves output information; it does not create cloud resources. ([HashiCorp Developer][9])

---

# Step 16: View Outputs

Run:

```powershell
terraform output
```

For one output:

```powershell
terraform output aws_account_id
```

For JSON output:

```powershell
terraform output -json
```

---

# Complete Verification Command Sequence

```powershell
terraform version
aws --version

aws configure --profile terraform-project
aws sts get-caller-identity --profile terraform-project

terraform init
terraform fmt
terraform validate
terraform plan
terraform apply
terraform output
```

# Success Checklist

You are ready to begin deployment when all of these work:

```text
[✓] terraform version
[✓] aws --version
[✓] aws sts get-caller-identity
[✓] terraform init
[✓] terraform fmt -check
[✓] terraform validate
[✓] terraform plan
[✓] Terraform displays your AWS account ID and region
```

At this verification stage, **no chargeable AWS infrastructure is deployed**. The first actual deployment will be the backend prerequisites or the initial VPC resources.

[1]: https://docs.aws.amazon.com/cli/latest/userguide/cli-chap-getting-started.html?utm_source=chatgpt.com "Getting started with the AWS CLI - AWS Command Line Interface"
[2]: https://developer.hashicorp.com/terraform/cli/commands/version?utm_source=chatgpt.com "terraform version command reference - HashiCorp Developer"
[3]: https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html?utm_source=chatgpt.com "Installing or updating to the latest version of the AWS CLI"
[4]: https://docs.aws.amazon.com/cli/latest/userguide/getting-started-quickstart.html?utm_source=chatgpt.com "Setting up the AWS CLI - AWS Command Line Interface"
[5]: https://docs.aws.amazon.com/cli/latest/reference/sts/get-caller-identity.html?utm_source=chatgpt.com "get-caller-identity — AWS CLI 2.35.24 Command Reference"
[6]: https://developer.hashicorp.com/terraform/cli/commands/init?utm_source=chatgpt.com "terraform init command reference - HashiCorp Developer"
[7]: https://developer.hashicorp.com/terraform/cli/commands/fmt?utm_source=chatgpt.com "terraform fmt command reference - HashiCorp Developer"
[8]: https://developer.hashicorp.com/terraform/cli/commands/validate?utm_source=chatgpt.com "terraform validate command reference - HashiCorp Developer"
[9]: https://developer.hashicorp.com/terraform/cli/commands/apply?utm_source=chatgpt.com "terraform apply command reference - HashiCorp Developer"


# Steps to Refresh Terraform with New AWS Credentials

When you update your AWS access key and secret key in your local `~/.aws/credentials` file, Terraform doesn’t automatically “refresh” them unless you restart or reload the environment. Here’s how you can make sure Terraform picks up the new credentials:

### 🔄 Steps to Refresh Terraform with New AWS Credentials
1. **Verify your credentials file**  
   Check that your new keys are correctly saved:
   ```bash
   cat ~/.aws/credentials
   ```
   Ensure the `[default]` profile (or whichever profile you’re using) has the updated `aws_access_key_id` and `aws_secret_access_key`.

2. **Clear any cached environment variables**  
   If you previously exported keys in your shell, they may override the credentials file. Run:
   ```bash
   unset AWS_ACCESS_KEY_ID
   unset AWS_SECRET_ACCESS_KEY
   ```
   Or restart your terminal session.

3. **Set the correct profile (if not default)**  
   If you’re using a named profile:
   ```bash
   export AWS_PROFILE=myprofile
   ```
   Terraform will then use that profile.

4. **Reinitialize Terraform**  
   Run:
   ```bash
   terraform init -reconfigure
   ```
   This forces Terraform to reload provider configurations.

5. **Validate with AWS CLI**  
   Test that the new credentials are working before running Terraform:
   ```bash
   aws sts get-caller-identity
   ```
   If this succeeds, Terraform will also use the new credentials.

---

👉 In short: update `~/.aws/credentials`, clear any old environment variables, set the right profile, and re-run `terraform init -reconfigure`.  

