# Phase 4 — Production-Grade Security Groups Module

In this phase, we will deploy three security groups:

```text
Internet
   |
   | HTTP/HTTPS
   v
ALB Security Group
   |
   | Application port: 8080
   v
EC2 Application Security Group
   |
   | MySQL port: 3306
   v
RDS Security Group
```

AWS security groups act as stateful virtual firewalls. Instead of allowing application and database traffic from broad CIDR ranges, we will reference the upstream security group. For example, the EC2 security group accepts application traffic only from the ALB security group, and RDS accepts MySQL traffic only from the EC2 security group. ([AWS Documentation][1])

## What will be deployed?

This phase creates:

* One ALB security group
* One application EC2 security group
* One RDS security group
* Their ingress and egress rules

It does **not** create the ALB, EC2 instances, or RDS yet.

---

# 1. Architecture

```text
                         Internet
                            |
                 TCP 80 and optionally 443
                            |
                            v
                +-----------------------+
                | ALB Security Group    |
                |                       |
                | Inbound:              |
                | 80 from allowed CIDR  |
                | 443 from allowed CIDR |
                +-----------+-----------+
                            |
                     TCP application port
                         default: 8080
                            |
                            v
                +-----------------------+
                | EC2 App Security Group|
                |                       |
                | Inbound:              |
                | 8080 from ALB SG      |
                +-----------+-----------+
                            |
                         TCP 3306
                            |
                            v
                +-----------------------+
                | RDS Security Group    |
                |                       |
                | Inbound:              |
                | 3306 from EC2 SG      |
                +-----------------------+
```

Because security groups are stateful, return traffic for an allowed connection is automatically permitted. ([AWS Documentation][1])

---

# 2. Updated project structure

```text
terraform-aws-production-infrastructure/
|
|-- backend.tf
|-- versions.tf
|-- providers.tf
|-- main.tf
|-- variables.tf
|-- outputs.tf
|-- terraform.tfvars
|
`-- modules/
    |-- network/
    |   |-- main.tf
    |   |-- variables.tf
    |   |-- outputs.tf
    |   `-- versions.tf
    |
    `-- security/
        |-- main.tf
        |-- variables.tf
        |-- outputs.tf
        `-- versions.tf
```

---

# 3. Create the security module

Run from the root project directory:

```powershell
New-Item modules\security -ItemType Directory -Force

New-Item modules\security\main.tf -ItemType File
New-Item modules\security\variables.tf -ItemType File
New-Item modules\security\outputs.tf -ItemType File
New-Item modules\security\versions.tf -ItemType File
```

Verify:

```powershell
tree modules /F
```

---

# 4. Module provider requirements

## `modules/security/versions.tf`

```hcl
terraform {
  required_version = ">= 1.12.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 6.0, < 7.0"
    }
  }
}
```

The root module configures the AWS provider. The child module only declares which provider it requires.

---

# 5. Security module variables

## `modules/security/variables.tf`

```hcl
variable "name" {
  description = "Base name used for security group resources."
  type        = string

  validation {
    condition     = length(trimspace(var.name)) >= 3
    error_message = "The name must contain at least three characters."
  }
}

variable "environment" {
  description = "Deployment environment."
  type        = string

  validation {
    condition = contains(
      ["dev", "qa", "uat", "staging", "prod"],
      lower(var.environment)
    )

    error_message = "Environment must be dev, qa, uat, staging, or prod."
  }
}

variable "vpc_id" {
  description = "ID of the VPC where security groups will be created."
  type        = string

  validation {
    condition     = startswith(var.vpc_id, "vpc-")
    error_message = "vpc_id must be a valid VPC ID beginning with vpc-."
  }
}

variable "application_port" {
  description = "Port on which the application listens."
  type        = number
  default     = 8080

  validation {
    condition = (
      var.application_port >= 1 &&
      var.application_port <= 65535
    )

    error_message = "application_port must be between 1 and 65535."
  }
}

variable "database_port" {
  description = "Database listener port."
  type        = number
  default     = 3306

  validation {
    condition = (
      var.database_port >= 1 &&
      var.database_port <= 65535
    )

    error_message = "database_port must be between 1 and 65535."
  }
}

variable "alb_ingress_cidr_blocks" {
  description = "IPv4 CIDR blocks permitted to reach the ALB."
  type        = set(string)
  default     = ["0.0.0.0/0"]

  validation {
    condition = alltrue([
      for cidr in var.alb_ingress_cidr_blocks :
      can(cidrnetmask(cidr))
    ])

    error_message = "Every ALB ingress value must be a valid IPv4 CIDR block."
  }
}

variable "enable_http" {
  description = "Enable inbound HTTP traffic to the ALB."
  type        = bool
  default     = true
}

variable "enable_https" {
  description = "Enable inbound HTTPS traffic to the ALB."
  type        = bool
  default     = false
}

variable "enable_ssh" {
  description = "Enable SSH access to the EC2 application security group."
  type        = bool
  default     = false
}

variable "ssh_ingress_cidr_blocks" {
  description = "IPv4 CIDR blocks permitted to connect through SSH."
  type        = set(string)
  default     = []

  validation {
    condition = alltrue([
      for cidr in var.ssh_ingress_cidr_blocks :
      can(cidrnetmask(cidr))
    ])

    error_message = "Every SSH ingress value must be a valid IPv4 CIDR block."
  }
}

variable "common_tags" {
  description = "Tags applied to every security group."
  type        = map(string)
  default     = {}
}
```

## Security decision

SSH is disabled by default:

```hcl
enable_ssh = false
```

Later, we will use AWS Systems Manager Session Manager for administrative access where possible. This avoids opening port 22 publicly.

---

# 6. Security groups

## `modules/security/main.tf`

```hcl
locals {
  resource_prefix = "${var.name}-${lower(var.environment)}"

  tags = merge(
    var.common_tags,
    {
      Environment = lower(var.environment)
      ManagedBy   = "Terraform"
      Module      = "security"
    }
  )
}

# ---------------------------------------------------------
# ALB security group
# ---------------------------------------------------------

resource "aws_security_group" "alb" {
  name_prefix = "${local.resource_prefix}-alb-"
  description = "Controls traffic reaching the application load balancer."
  vpc_id      = var.vpc_id

  tags = merge(
    local.tags,
    {
      Name = "${local.resource_prefix}-alb-sg"
      Tier = "load-balancer"
    }
  )

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_vpc_security_group_ingress_rule" "alb_http" {
  for_each = var.enable_http ? var.alb_ingress_cidr_blocks : toset([])

  security_group_id = aws_security_group.alb.id

  description = "Allow HTTP traffic to the application load balancer."

  ip_protocol = "tcp"
  from_port   = 80
  to_port     = 80
  cidr_ipv4   = each.value
}

resource "aws_vpc_security_group_ingress_rule" "alb_https" {
  for_each = var.enable_https ? var.alb_ingress_cidr_blocks : toset([])

  security_group_id = aws_security_group.alb.id

  description = "Allow HTTPS traffic to the application load balancer."

  ip_protocol = "tcp"
  from_port   = 443
  to_port     = 443
  cidr_ipv4   = each.value
}

# ---------------------------------------------------------
# EC2 application security group
# ---------------------------------------------------------

resource "aws_security_group" "application" {
  name_prefix = "${local.resource_prefix}-app-"
  description = "Controls traffic reaching application EC2 instances."
  vpc_id      = var.vpc_id

  tags = merge(
    local.tags,
    {
      Name = "${local.resource_prefix}-app-sg"
      Tier = "application"
    }
  )

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_vpc_security_group_ingress_rule" "application_from_alb" {
  security_group_id = aws_security_group.application.id

  description = "Allow application traffic only from the ALB."

  referenced_security_group_id = aws_security_group.alb.id

  ip_protocol = "tcp"
  from_port   = var.application_port
  to_port     = var.application_port
}

resource "aws_vpc_security_group_ingress_rule" "application_ssh" {
  for_each = var.enable_ssh ? var.ssh_ingress_cidr_blocks : toset([])

  security_group_id = aws_security_group.application.id

  description = "Allow restricted SSH administration."

  ip_protocol = "tcp"
  from_port   = 22
  to_port     = 22
  cidr_ipv4   = each.value
}

# ---------------------------------------------------------
# RDS security group
# ---------------------------------------------------------

resource "aws_security_group" "database" {
  name_prefix = "${local.resource_prefix}-db-"
  description = "Controls traffic reaching the RDS database."
  vpc_id      = var.vpc_id

  tags = merge(
    local.tags,
    {
      Name = "${local.resource_prefix}-db-sg"
      Tier = "database"
    }
  )

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_vpc_security_group_ingress_rule" "database_from_application" {
  security_group_id = aws_security_group.database.id

  description = "Allow database traffic only from application instances."

  referenced_security_group_id = aws_security_group.application.id

  ip_protocol = "tcp"
  from_port   = var.database_port
  to_port     = var.database_port
}

# ---------------------------------------------------------
# ALB outbound rules
# ---------------------------------------------------------

resource "aws_vpc_security_group_egress_rule" "alb_to_application" {
  security_group_id = aws_security_group.alb.id

  description = "Allow ALB traffic to application instances."

  referenced_security_group_id = aws_security_group.application.id

  ip_protocol = "tcp"
  from_port   = var.application_port
  to_port     = var.application_port
}

# ---------------------------------------------------------
# Application outbound rules
# ---------------------------------------------------------

resource "aws_vpc_security_group_egress_rule" "application_to_database" {
  security_group_id = aws_security_group.application.id

  description = "Allow application instances to connect to the database."

  referenced_security_group_id = aws_security_group.database.id

  ip_protocol = "tcp"
  from_port   = var.database_port
  to_port     = var.database_port
}

resource "aws_vpc_security_group_egress_rule" "application_http" {
  security_group_id = aws_security_group.application.id

  description = "Allow HTTP access for operating system package repositories."

  cidr_ipv4   = "0.0.0.0/0"
  ip_protocol = "tcp"
  from_port   = 80
  to_port     = 80
}

resource "aws_vpc_security_group_egress_rule" "application_https" {
  security_group_id = aws_security_group.application.id

  description = "Allow HTTPS access for package repositories and AWS APIs."

  cidr_ipv4   = "0.0.0.0/0"
  ip_protocol = "tcp"
  from_port   = 443
  to_port     = 443
}
```

The module uses standalone security-group rule resources rather than embedding all rules inside `aws_security_group`. This gives each rule its own Terraform address and makes rule changes easier to review in a plan.

The dependency between security groups is implicit. For example:

```hcl
referenced_security_group_id = aws_security_group.alb.id
```

Terraform sees the reference and creates the ALB security group before creating the application ingress rule. Terraform resources and their references form the dependency graph used during planning and applying. ([HashiCorp Developer][2])

---

# 7. Important explanation: security-group references

This rule:

```hcl
referenced_security_group_id = aws_security_group.alb.id
```

does not mean:

> Allow traffic from every IP address in the ALB subnet.

It means:

> Allow traffic originating from network interfaces associated with the referenced ALB security group.

AWS permits security group rules to use another security group as their source or destination. ([AWS Documentation][3])

This is preferable to:

```hcl
cidr_ipv4 = "10.0.0.0/16"
```

because the broader VPC CIDR could permit traffic from unrelated resources.

---

# 8. Module outputs

## `modules/security/outputs.tf`

```hcl
output "alb_security_group_id" {
  description = "ID of the Application Load Balancer security group."
  value       = aws_security_group.alb.id
}

output "application_security_group_id" {
  description = "ID of the application EC2 security group."
  value       = aws_security_group.application.id
}

output "database_security_group_id" {
  description = "ID of the RDS database security group."
  value       = aws_security_group.database.id
}

output "security_group_ids" {
  description = "Map containing all security group IDs."

  value = {
    alb         = aws_security_group.alb.id
    application = aws_security_group.application.id
    database    = aws_security_group.database.id
  }
}
```

---

# 9. Add root variables

Add these variables to the root `variables.tf`:

```hcl
variable "application_port" {
  description = "Port used by the application."
  type        = number
  default     = 8080
}

variable "database_port" {
  description = "Port used by the database."
  type        = number
  default     = 3306
}

variable "alb_ingress_cidr_blocks" {
  description = "CIDR blocks allowed to access the ALB."
  type        = set(string)
  default     = ["0.0.0.0/0"]
}

variable "enable_http" {
  description = "Enable HTTP ingress to the ALB."
  type        = bool
  default     = true
}

variable "enable_https" {
  description = "Enable HTTPS ingress to the ALB."
  type        = bool
  default     = false
}

variable "enable_ssh" {
  description = "Enable SSH access to application EC2 instances."
  type        = bool
  default     = false
}

variable "ssh_ingress_cidr_blocks" {
  description = "CIDR blocks allowed to use SSH."
  type        = set(string)
  default     = []
}
```

---

# 10. Call the security module

Add this module block to the root `main.tf`, after the network module:

```hcl
module "security" {
  source = "./modules/security"

  name        = var.project_name
  environment = var.environment

  vpc_id = module.network.vpc_id

  application_port = var.application_port
  database_port    = var.database_port

  alb_ingress_cidr_blocks = var.alb_ingress_cidr_blocks

  enable_http  = var.enable_http
  enable_https = var.enable_https

  enable_ssh             = var.enable_ssh
  ssh_ingress_cidr_blocks = var.ssh_ingress_cidr_blocks

  common_tags = local.common_tags
}
```

The line:

```hcl
vpc_id = module.network.vpc_id
```

creates an implicit module dependency:

```text
Network module
     |
     | module.network.vpc_id
     v
Security module
```

You do not need:

```hcl
depends_on = [module.network]
```

because Terraform can already infer the dependency from the output reference.

---

# 11. Development values

Add these values to `terraform.tfvars`:

```hcl
application_port = 8080
database_port    = 3306

alb_ingress_cidr_blocks = [
  "0.0.0.0/0"
]

enable_http  = true
enable_https = false

enable_ssh = false

ssh_ingress_cidr_blocks = []
```

For the first ALB deployment, HTTP is enabled because we have not created an ACM certificate yet.

Later, the production configuration should use:

```hcl
enable_http  = false
enable_https = true
```

or redirect HTTP to HTTPS after configuring the ALB listener and certificate.

---

# 12. Optional restricted SSH configuration

The safer default is:

```hcl
enable_ssh = false
```

For a temporary learning test, obtain your public IPv4 address and use a `/32` CIDR:

```hcl
enable_ssh = true

ssh_ingress_cidr_blocks = [
  "YOUR_PUBLIC_IP/32"
]
```

Do not use:

```hcl
ssh_ingress_cidr_blocks = [
  "0.0.0.0/0"
]
```

Opening SSH to the entire internet is not suitable for this project.

---

# 13. Root outputs

Add these to root `outputs.tf`:

```hcl
output "alb_security_group_id" {
  description = "ALB security group ID."
  value       = module.security.alb_security_group_id
}

output "application_security_group_id" {
  description = "Application EC2 security group ID."
  value       = module.security.application_security_group_id
}

output "database_security_group_id" {
  description = "RDS security group ID."
  value       = module.security.database_security_group_id
}
```

---

# 14. Initialize and validate

Because a new local module was added, run:

```powershell
terraform init
terraform fmt -recursive
terraform validate
```

Expected validation result:

```text
Success! The configuration is valid.
```

---

# 15. Create and review the plan

```powershell
terraform plan -out=security.tfplan
```

Review the saved plan:

```powershell
terraform show security.tfplan
```

The plan should mainly show:

```text
3 security groups
9 security group rules
```

With the default values, the rule count should be:

```text
ALB inbound HTTP             1
ALB outbound to app          1

App inbound from ALB         1
App outbound to RDS          1
App outbound HTTP            1
App outbound HTTPS           1

RDS inbound from app         1
--------------------------------
Total                        7
```

HTTPS ingress adds another rule when enabled. SSH adds one rule per configured CIDR.

The exact plan count can differ depending on the number of ALB and SSH CIDRs.

---

# 16. Apply the saved plan

```powershell
terraform apply security.tfplan
```

Because you are applying a saved plan, Terraform should not ask you to type `yes`.

---

# 17. Verify through Terraform

Display the outputs:

```powershell
terraform output
```

List security resources from state:

```powershell
terraform state list | Select-String "security"
```

Expected resources include:

```text
module.security.aws_security_group.alb
module.security.aws_security_group.application
module.security.aws_security_group.database

module.security.aws_vpc_security_group_ingress_rule.alb_http
module.security.aws_vpc_security_group_ingress_rule.application_from_alb
module.security.aws_vpc_security_group_ingress_rule.database_from_application
```

Inspect one security group:

```powershell
terraform state show module.security.aws_security_group.application
```

---

# 18. Verify with AWS CLI

Get the VPC ID:

```powershell
terraform output -raw vpc_id
```

List the project's security groups:

```powershell
$VpcId = terraform output -raw vpc_id

aws ec2 describe-security-groups `
  --filters "Name=vpc-id,Values=$VpcId" `
  --query "SecurityGroups[*].[GroupName,GroupId,Description]" `
  --output table `
  --profile terraform-project `
  --region ap-south-1
```

Expected groups:

```text
terraform-associate-dev-alb-...
terraform-associate-dev-app-...
terraform-associate-dev-db-...
```

---

# 19. Verify in the AWS Console

Navigate to:

```text
AWS Console
  -> VPC
  -> Security groups
```

Verify the following:

## ALB security group

Inbound:

```text
TCP 80
Source: 0.0.0.0/0
```

Outbound:

```text
TCP 8080
Destination: Application security group
```

## Application security group

Inbound:

```text
TCP 8080
Source: ALB security group
```

Outbound:

```text
TCP 3306 -> RDS security group
TCP 80   -> 0.0.0.0/0
TCP 443  -> 0.0.0.0/0
```

## Database security group

Inbound:

```text
TCP 3306
Source: Application security group
```

RDS security groups commonly allow the database port, such as TCP 3306 for MySQL, from the application tier that requires database access. ([AWS Documentation][4])

---

# 20. Why use `name_prefix`?

The security groups use:

```hcl
name_prefix = "${local.resource_prefix}-alb-"
```

rather than:

```hcl
name = "${local.resource_prefix}-alb-sg"
```

Security-group names cannot be duplicated inside the same VPC. If a security group must be replaced, `create_before_destroy` needs Terraform to create the replacement before deleting the existing group.

Using `name_prefix` allows AWS to generate a unique suffix:

```text
terraform-associate-dev-alb-20260803113000123400000001
```

This works safely with:

```hcl
lifecycle {
  create_before_destroy = true
}
```

Terraform's lifecycle settings can create a replacement before destroying the current resource when a change requires replacement. ([HashiCorp Developer][5])

---

# 21. Important production considerations

## HTTP versus HTTPS

For learning:

```hcl
enable_http  = true
enable_https = false
```

For production:

```hcl
enable_http  = true
enable_https = true
```

Then configure the ALB HTTP listener to redirect port 80 to port 443.

## SSH

Preferred:

```hcl
enable_ssh = false
```

Use Systems Manager Session Manager in a later phase.

## Database exposure

Never configure:

```hcl
cidr_ipv4 = "0.0.0.0/0"
from_port = 3306
```

for the database security group.

Only the application security group should be able to reach RDS.

## Security-group references

Prefer:

```hcl
referenced_security_group_id = aws_security_group.application.id
```

over broad network ranges wherever resource-to-resource access is intended.

---

# Notebook notes

```text
Topic: Security Groups Module

Security Group
--------------
A stateful virtual firewall controlling inbound and outbound traffic.

Architecture
------------
Internet
  -> ALB SG
  -> Application SG
  -> Database SG

ALB SG
------
Inbound:
- HTTP 80
- HTTPS 443 when enabled

Outbound:
- Application port to App SG

Application SG
--------------
Inbound:
- Application port from ALB SG

Outbound:
- MySQL 3306 to DB SG
- HTTP/HTTPS for package repositories and APIs

Database SG
-----------
Inbound:
- MySQL 3306 only from App SG

Key Terraform Resources
-----------------------
aws_security_group
aws_vpc_security_group_ingress_rule
aws_vpc_security_group_egress_rule

Best Practices
--------------
- Reference security groups instead of broad CIDRs
- Do not expose RDS publicly
- Disable SSH by default
- Use name_prefix with create_before_destroy
- Use separate Terraform resources for individual rules
```

# Exam points

* Security-group references create implicit dependencies.
* `for_each` creates one rule for each configured CIDR.
* A conditional expression can create zero resources:

```hcl
for_each = var.enable_http ? var.alb_ingress_cidr_blocks : toset([])
```

* `create_before_destroy` belongs inside a `lifecycle` block.
* Module outputs are consumed as:

```hcl
module.security.application_security_group_id
```

* Security-group rule changes are applied to associated resources without recreating those resources. ([AWS Documentation][6])

