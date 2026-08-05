
---

# 🎯 Phase 5 – IAM Module

## Goal

Create a reusable IAM module that provisions:

```text
                   IAM
                    │
            IAM Role (EC2)
                    │
          IAM Policy Attachments
                    │
         IAM Instance Profile
                    │
                    ▼
          (Used by EC2 in Phase 7)
```

---

# What We Will Build

```text
modules/
└── iam/
    ├── main.tf
    ├── variables.tf
    ├── outputs.tf
    └── versions.tf
```

---

# AWS Architecture

```text
                    EC2 Instance
                         │
                IAM Instance Profile
                         │
                    IAM Role
                         │
        ┌────────────────┼─────────────────┐
        │                │                 │
        ▼                ▼                 ▼
    CloudWatch         SSM            S3 Read
```

Notice:

❌ No Access Key

❌ No Secret Key

This is exactly how production AWS environments work.

---

# Why Do We Need an IAM Role?

Without IAM Role:

```text
EC2
   │
Access Key
Secret Key
```

Problems:

* Credentials stored on disk
* Difficult to rotate
* Security risk

---

With IAM Role:

```text
EC2
   │
Instance Profile
   │
IAM Role
   │
Temporary Credentials
```

AWS automatically rotates these credentials.

---

# Folder Structure

Create the module.

PowerShell:

```powershell
New-Item modules\iam -ItemType Directory

New-Item modules\iam\main.tf -ItemType File
New-Item modules\iam\variables.tf -ItemType File
New-Item modules\iam\outputs.tf -ItemType File
New-Item modules\iam\versions.tf -ItemType File
```

---

# Step 1 – versions.tf

```hcl
terraform {

  required_version = ">=1.12.0"

  required_providers {

    aws = {

      source = "hashicorp/aws"

      version = "~>6.0"

    }

  }

}
```

---

# Step 2 – variables.tf

```hcl
variable "name" {

  description = "Project name"

  type = string

}

variable "environment" {

  description = "Deployment environment"

  type = string

}

variable "common_tags" {

  type = map(string)

  default = {}

}
```

---

# Step 3 – locals

Inside **main.tf**

```hcl
locals {

  resource_prefix = "${var.name}-${var.environment}"

}
```

---

# Step 4 – IAM Role

```hcl
resource "aws_iam_role" "ec2" {

  name = "${local.resource_prefix}-ec2-role"

  assume_role_policy = jsonencode({

    Version = "2012-10-17"

    Statement = [

      {

        Effect = "Allow"

        Principal = {

          Service = "ec2.amazonaws.com"

        }

        Action = "sts:AssumeRole"

      }

    ]

  })

  tags = merge(

    var.common_tags,

    {

      Name = "${local.resource_prefix}-ec2-role"

    }

  )

}
```

---

# What is AssumeRole Policy?

This policy answers:

> **Who is allowed to assume this role?**

Here:

```json
Principal

↓

ec2.amazonaws.com
```

Meaning:

Only EC2 can use this role.

---

# Why jsonencode()?

Instead of writing JSON manually:

```json
{
...
}
```

Terraform converts:

```hcl
jsonencode({

})
```

into valid JSON.

Much cleaner.

---

# Step 5 – Attach AWS Managed Policies

Production EC2 usually needs:

---

## Systems Manager

```hcl
resource "aws_iam_role_policy_attachment" "ssm" {

  role = aws_iam_role.ec2.name

  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"

}
```

This allows:

* Session Manager
* Run Command
* Patch Manager

---

## CloudWatch Agent

```hcl
resource "aws_iam_role_policy_attachment" "cloudwatch" {

  role = aws_iam_role.ec2.name

  policy_arn = "arn:aws:iam::aws:policy/CloudWatchAgentServerPolicy"

}
```

Allows:

* Publish Logs
* Publish Metrics

---

# Optional

S3 Read Only

```hcl
resource "aws_iam_role_policy_attachment" "s3" {

  role = aws_iam_role.ec2.name

  policy_arn = "arn:aws:iam::aws:policy/AmazonS3ReadOnlyAccess"

}
```

We'll keep this for learning.

---

# Step 6 – Instance Profile

```hcl
resource "aws_iam_instance_profile" "ec2" {

  name = "${local.resource_prefix}-instance-profile"

  role = aws_iam_role.ec2.name

}
```

---

# Why Instance Profile?

Many people think:

EC2

↓

IAM Role

Wrong.

Actually:

```text
EC2

↓

Instance Profile

↓

IAM Role
```

EC2 can only attach an **Instance Profile**.

The Instance Profile contains the IAM Role.

---

# Step 7 – Outputs

outputs.tf

```hcl
output "instance_profile_name" {

  value = aws_iam_instance_profile.ec2.name

}

output "role_name" {

  value = aws_iam_role.ec2.name

}

output "role_arn" {

  value = aws_iam_role.ec2.arn

}
```

---

# Step 8 – Root Module

main.tf

```hcl
module "iam" {

  source = "./modules/iam"

  name = var.project_name

  environment = var.environment

  common_tags = local.common_tags

}
```

---

# Step 9 – Root Outputs

```hcl
output "instance_profile" {

  value = module.iam.instance_profile_name

}
```

---

# Step 10 – Deploy

Run:

```powershell
terraform fmt -recursive

terraform validate

terraform plan -out=iam.tfplan
```

Expected:

```text
1 IAM Role

3 Policy Attachments

1 Instance Profile
```

Apply:

```powershell
terraform apply iam.tfplan
```

---

# Step 11 – Verify AWS

Console

```text
IAM

↓

Roles
```

Should see

```text
terraform-associate-dev-ec2-role
```

---

Check

```text
Attached Policies
```

Expected

```text
AmazonSSMManagedInstanceCore

CloudWatchAgentServerPolicy

AmazonS3ReadOnlyAccess
```

---

Check

```text
IAM

↓

Instance Profiles
```

Should see

```text
terraform-associate-dev-instance-profile
```

---

# Verify Terraform

```powershell
terraform output
```

Should show

```text
instance_profile

role_name

role_arn
```

---

# 📝 Notebook Notes

## IAM Role

Identity with permissions.

---

## Instance Profile

Container that allows EC2 to use an IAM Role.

EC2 attaches:

```text
Instance Profile

↓

IAM Role
```

---

## Assume Role Policy

Defines:

Who can assume the role.

Example:

```text
EC2

↓

sts:AssumeRole
```

---

## Attached Policies

* AmazonSSMManagedInstanceCore
* CloudWatchAgentServerPolicy
* AmazonS3ReadOnlyAccess

---

## jsonencode()

Converts Terraform objects into JSON.

---

# 🎯 Associate 004 Exam Tips

✅ EC2 cannot directly attach an IAM Role.

It attaches an:

```text
IAM Instance Profile
```

---

✅ Assume Role Policy defines:

Who can use the role.

---

✅ IAM permissions come from:

Policies.

---

# 💼 Interview Questions

### Q1

Why use IAM Role instead of Access Keys?

**Answer**

* No hardcoded credentials
* Temporary credentials
* Automatic rotation
* Better security

---

### Q2

Why is Instance Profile required?

**Answer**

Because EC2 instances attach Instance Profiles, not IAM Roles directly.

---

### Q3

What is AssumeRole Policy?

**Answer**

A trust policy that specifies which AWS service or principal is allowed to assume the IAM Role.

---

