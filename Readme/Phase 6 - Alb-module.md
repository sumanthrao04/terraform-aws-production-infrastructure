# Phase 6 — Production-Grade Application Load Balancer Module

This phase creates:

* Internet-facing Application Load Balancer
* Application target group
* HTTP listener
* Optional HTTPS listener
* Optional HTTP-to-HTTPS redirect
* Configurable health checks
* Deletion protection option
* Useful outputs for the Auto Scaling Group phase

The Auto Scaling Group and EC2 instances will be created in Phase 7. Therefore, the target group will initially have **no registered targets**.

AWS Application Load Balancer target groups route requests to registered targets using the configured protocol and port. Health checks are configured per target group, and the load balancer sends traffic only to targets considered healthy. ([AWS Documentation][1])

---

# 1. Phase 6 architecture

```text
                              Internet
                                  |
                         HTTP 80 / HTTPS 443
                                  |
                                  v
                  +-------------------------------+
                  | Application Load Balancer     |
                  |                               |
                  | Public Subnet AZ-A            |
                  | Public Subnet AZ-B            |
                  +---------------+---------------+
                                  |
                            ALB Listener
                                  |
                                  v
                       +--------------------+
                       | Target Group       |
                       | HTTP : 8080        |
                       | Health: /health    |
                       +---------+----------+
                                 |
                                 |
                      Phase 7: Auto Scaling Group
                         +-------+-------+
                         |               |
                        EC2             EC2
                    Private AZ-A    Private AZ-B
```

The internet-facing ALB must use public subnets that have routing to an Internet Gateway. Its security group must allow client traffic on the listener ports and outbound traffic to the application targets on the application and health-check ports. ([AWS Documentation][2])

---

# 2. Resources deployed

With HTTP enabled and HTTPS disabled, this module creates:

```text
1 Application Load Balancer
1 Target Group
1 HTTP Listener
```

With HTTPS enabled, it also creates:

```text
1 HTTPS Listener
```

This phase does not create:

* EC2 instances
* Auto Scaling Group
* Target group attachments
* ACM certificate
* Route 53 record

---

# 3. Updated folder structure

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
    |-- security/
    |-- iam/
    |
    `-- alb/
        |-- main.tf
        |-- variables.tf
        |-- outputs.tf
        `-- versions.tf
```

---

# 4. Create the module files

Run from the root project directory:

```powershell
New-Item modules\alb -ItemType Directory -Force

New-Item modules\alb\main.tf -ItemType File -Force
New-Item modules\alb\variables.tf -ItemType File -Force
New-Item modules\alb\outputs.tf -ItemType File -Force
New-Item modules\alb\versions.tf -ItemType File -Force
```

Verify:

```powershell
tree modules /F
```

---

# 5. Module provider requirements

## `modules/alb/versions.tf`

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

---

# 6. Module variables

## `modules/alb/variables.tf`

```hcl
variable "name" {
  description = "Base name used for Application Load Balancer resources."
  type        = string

  validation {
    condition = (
      length(trimspace(var.name)) >= 3 &&
      length(var.name) <= 20 &&
      can(regex("^[a-zA-Z0-9-]+$", var.name))
    )

    error_message = "name must contain 3-20 letters, numbers, or hyphens."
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

    error_message = "environment must be dev, qa, uat, staging, or prod."
  }
}

variable "vpc_id" {
  description = "ID of the VPC containing the target group."
  type        = string

  validation {
    condition     = startswith(var.vpc_id, "vpc-")
    error_message = "vpc_id must begin with vpc-."
  }
}

variable "public_subnet_ids" {
  description = "Public subnet IDs used by the internet-facing ALB."
  type        = set(string)

  validation {
    condition = (
      length(var.public_subnet_ids) >= 2 &&
      alltrue([
        for subnet_id in var.public_subnet_ids :
        startswith(subnet_id, "subnet-")
      ])
    )

    error_message = "Provide at least two valid public subnet IDs."
  }
}

variable "security_group_ids" {
  description = "Security group IDs attached to the ALB."
  type        = set(string)

  validation {
    condition = (
      length(var.security_group_ids) >= 1 &&
      alltrue([
        for security_group_id in var.security_group_ids :
        startswith(security_group_id, "sg-")
      ])
    )

    error_message = "Provide at least one valid security group ID."
  }
}

variable "internal" {
  description = "Whether the load balancer is internal."
  type        = bool
  default     = false
}

variable "ip_address_type" {
  description = "IP address type used by the load balancer."
  type        = string
  default     = "ipv4"

  validation {
    condition = contains(
      ["ipv4", "dualstack"],
      var.ip_address_type
    )

    error_message = "ip_address_type must be ipv4 or dualstack."
  }
}

variable "application_port" {
  description = "Port on which application targets receive traffic."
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

variable "target_protocol" {
  description = "Protocol used between the ALB and application targets."
  type        = string
  default     = "HTTP"

  validation {
    condition = contains(
      ["HTTP", "HTTPS"],
      upper(var.target_protocol)
    )

    error_message = "target_protocol must be HTTP or HTTPS."
  }
}

variable "target_type" {
  description = "Type of targets registered with the target group."
  type        = string
  default     = "instance"

  validation {
    condition = contains(
      ["instance", "ip"],
      var.target_type
    )

    error_message = "target_type must be instance or ip."
  }
}

variable "enable_http" {
  description = "Create an HTTP listener on port 80."
  type        = bool
  default     = true
}

variable "enable_https" {
  description = "Create an HTTPS listener on port 443."
  type        = bool
  default     = false
}

variable "certificate_arn" {
  description = "ACM certificate ARN used by the HTTPS listener."
  type        = string
  default     = null
  nullable    = true
}

variable "http_redirect_to_https" {
  description = "Redirect HTTP requests to HTTPS when HTTPS is enabled."
  type        = bool
  default     = true
}

variable "ssl_policy" {
  description = "TLS security policy used by the HTTPS listener."
  type        = string
  default     = "ELBSecurityPolicy-TLS13-1-2-2021-06"
}

variable "health_check_enabled" {
  description = "Enable target group health checks."
  type        = bool
  default     = true
}

variable "health_check_path" {
  description = "HTTP path used for target health checks."
  type        = string
  default     = "/health"

  validation {
    condition     = startswith(var.health_check_path, "/")
    error_message = "health_check_path must begin with /."
  }
}

variable "health_check_port" {
  description = "Port used for health checks. Use traffic-port to use the target group port."
  type        = string
  default     = "traffic-port"
}

variable "health_check_protocol" {
  description = "Protocol used for health checks."
  type        = string
  default     = "HTTP"

  validation {
    condition = contains(
      ["HTTP", "HTTPS"],
      upper(var.health_check_protocol)
    )

    error_message = "health_check_protocol must be HTTP or HTTPS."
  }
}

variable "health_check_matcher" {
  description = "HTTP response codes considered successful."
  type        = string
  default     = "200-399"
}

variable "health_check_interval" {
  description = "Seconds between target health checks."
  type        = number
  default     = 30

  validation {
    condition = (
      var.health_check_interval >= 5 &&
      var.health_check_interval <= 300
    )

    error_message = "health_check_interval must be between 5 and 300 seconds."
  }
}

variable "health_check_timeout" {
  description = "Seconds before a health check times out."
  type        = number
  default     = 5

  validation {
    condition = (
      var.health_check_timeout >= 2 &&
      var.health_check_timeout <= 120
    )

    error_message = "health_check_timeout must be between 2 and 120 seconds."
  }
}

variable "healthy_threshold" {
  description = "Successful checks required before a target becomes healthy."
  type        = number
  default     = 2

  validation {
    condition = (
      var.healthy_threshold >= 2 &&
      var.healthy_threshold <= 10
    )

    error_message = "healthy_threshold must be between 2 and 10."
  }
}

variable "unhealthy_threshold" {
  description = "Failed checks required before a target becomes unhealthy."
  type        = number
  default     = 2

  validation {
    condition = (
      var.unhealthy_threshold >= 2 &&
      var.unhealthy_threshold <= 10
    )

    error_message = "unhealthy_threshold must be between 2 and 10."
  }
}

variable "deregistration_delay" {
  description = "Seconds to wait before deregistering a target."
  type        = number
  default     = 30

  validation {
    condition = (
      var.deregistration_delay >= 0 &&
      var.deregistration_delay <= 3600
    )

    error_message = "deregistration_delay must be between 0 and 3600."
  }
}

variable "enable_deletion_protection" {
  description = "Prevent deletion of the ALB through the AWS API."
  type        = bool
  default     = false
}

variable "drop_invalid_header_fields" {
  description = "Drop HTTP headers containing invalid fields."
  type        = bool
  default     = true
}

variable "enable_http2" {
  description = "Enable HTTP/2 on the Application Load Balancer."
  type        = bool
  default     = true
}

variable "idle_timeout" {
  description = "Connection idle timeout in seconds."
  type        = number
  default     = 60

  validation {
    condition = (
      var.idle_timeout >= 1 &&
      var.idle_timeout <= 4000
    )

    error_message = "idle_timeout must be between 1 and 4000 seconds."
  }
}

variable "common_tags" {
  description = "Tags applied to resources created by this module."
  type        = map(string)
  default     = {}
}
```

AWS supports target types such as `instance`, `ip`, and `lambda` for Application Load Balancer target groups. For our Auto Scaling Group, `instance` is appropriate because targets will be registered by EC2 instance ID. ([AWS Documentation][1])

---

# 7. Create the ALB, target group, and listeners

## `modules/alb/main.tf`

```hcl
locals {
  environment = lower(var.environment)

  resource_prefix = substr(
    "${var.name}-${local.environment}",
    0,
    24
  )

  alb_name = substr(
    "${local.resource_prefix}-alb",
    0,
    32
  )

  target_group_name = substr(
    "${local.resource_prefix}-app-tg",
    0,
    32
  )

  tags = merge(
    var.common_tags,
    {
      Environment = local.environment
      ManagedBy   = "Terraform"
      Module      = "alb"
    }
  )
}

# ---------------------------------------------------------
# Application Load Balancer
# ---------------------------------------------------------

resource "aws_lb" "this" {
  name = local.alb_name

  internal           = var.internal
  load_balancer_type = "application"
  ip_address_type    = var.ip_address_type

  security_groups = tolist(var.security_group_ids)
  subnets         = tolist(var.public_subnet_ids)

  enable_deletion_protection       = var.enable_deletion_protection
  drop_invalid_header_fields       = var.drop_invalid_header_fields
  enable_http2                     = var.enable_http2
  idle_timeout                     = var.idle_timeout
  enable_cross_zone_load_balancing = true

  tags = merge(
    local.tags,
    {
      Name = local.alb_name
      Tier = "load-balancer"
    }
  )

  lifecycle {
    precondition {
      condition = (
        var.enable_http ||
        var.enable_https
      )

      error_message = "At least one ALB listener must be enabled."
    }

    precondition {
      condition = (
        !var.enable_https ||
        (
          var.certificate_arn != null &&
          startswith(var.certificate_arn, "arn:aws:acm:")
        )
      )

      error_message = "certificate_arn must be provided when HTTPS is enabled."
    }

    precondition {
      condition = (
        !var.http_redirect_to_https ||
        var.enable_https
      )

      error_message = "http_redirect_to_https requires enable_https to be true."
    }
  }
}

# ---------------------------------------------------------
# Application target group
# ---------------------------------------------------------

resource "aws_lb_target_group" "application" {
  name = local.target_group_name

  vpc_id     = var.vpc_id
  port       = var.application_port
  protocol   = upper(var.target_protocol)
  target_type = var.target_type

  deregistration_delay = var.deregistration_delay

  load_balancing_algorithm_type = "round_robin"

  health_check {
    enabled = var.health_check_enabled

    protocol = upper(var.health_check_protocol)
    port     = var.health_check_port
    path     = var.health_check_path
    matcher  = var.health_check_matcher

    interval = var.health_check_interval
    timeout  = var.health_check_timeout

    healthy_threshold   = var.healthy_threshold
    unhealthy_threshold = var.unhealthy_threshold
  }

  tags = merge(
    local.tags,
    {
      Name = local.target_group_name
      Tier = "application"
    }
  )

  lifecycle {
    create_before_destroy = true

    precondition {
      condition = (
        var.health_check_timeout <
        var.health_check_interval
      )

      error_message = "health_check_timeout must be less than health_check_interval."
    }
  }
}

# ---------------------------------------------------------
# HTTP listener
#
# When HTTPS is enabled and redirect is requested:
# HTTP 80 -> HTTPS 443
#
# Otherwise:
# HTTP 80 -> Application target group
# ---------------------------------------------------------

resource "aws_lb_listener" "http" {
  count = var.enable_http ? 1 : 0

  load_balancer_arn = aws_lb.this.arn

  port     = 80
  protocol = "HTTP"

  dynamic "default_action" {
    for_each = (
      var.enable_https &&
      var.http_redirect_to_https
    ) ? [1] : []

    content {
      type = "redirect"

      redirect {
        protocol    = "HTTPS"
        port        = "443"
        status_code = "HTTP_301"
      }
    }
  }

  dynamic "default_action" {
    for_each = (
      var.enable_https &&
      var.http_redirect_to_https
    ) ? [] : [1]

    content {
      type             = "forward"
      target_group_arn = aws_lb_target_group.application.arn
    }
  }

  tags = merge(
    local.tags,
    {
      Name = "${local.resource_prefix}-http-listener"
    }
  )
}

# ---------------------------------------------------------
# HTTPS listener
# ---------------------------------------------------------

resource "aws_lb_listener" "https" {
  count = var.enable_https ? 1 : 0

  load_balancer_arn = aws_lb.this.arn

  port            = 443
  protocol        = "HTTPS"
  ssl_policy      = var.ssl_policy
  certificate_arn = var.certificate_arn

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.application.arn
  }

  tags = merge(
    local.tags,
    {
      Name = "${local.resource_prefix}-https-listener"
    }
  )
}
```

Health-check failures cause the target to be removed from service after the unhealthy threshold is reached. Consecutive successful health checks return it to service after the healthy threshold is reached. ([AWS Documentation][3])

---

# 8. Important formatting correction

Ensure this section is aligned correctly:

```hcl
resource "aws_lb_target_group" "application" {
  name = local.target_group_name

  vpc_id      = var.vpc_id
  port        = var.application_port
  protocol    = upper(var.target_protocol)
  target_type = var.target_type
```

Running `terraform fmt -recursive` will align it automatically.

---

# 9. Module outputs

## `modules/alb/outputs.tf`

```hcl
output "load_balancer_id" {
  description = "ID of the Application Load Balancer."
  value       = aws_lb.this.id
}

output "load_balancer_arn" {
  description = "ARN of the Application Load Balancer."
  value       = aws_lb.this.arn
}

output "load_balancer_name" {
  description = "Name of the Application Load Balancer."
  value       = aws_lb.this.name
}

output "load_balancer_dns_name" {
  description = "DNS name of the Application Load Balancer."
  value       = aws_lb.this.dns_name
}

output "load_balancer_zone_id" {
  description = "Route 53 hosted zone ID of the Application Load Balancer."
  value       = aws_lb.this.zone_id
}

output "target_group_arn" {
  description = "ARN of the application target group."
  value       = aws_lb_target_group.application.arn
}

output "target_group_name" {
  description = "Name of the application target group."
  value       = aws_lb_target_group.application.name
}

output "http_listener_arn" {
  description = "ARN of the HTTP listener, when enabled."
  value       = try(aws_lb_listener.http[0].arn, null)
}

output "https_listener_arn" {
  description = "ARN of the HTTPS listener, when enabled."
  value       = try(aws_lb_listener.https[0].arn, null)
}

output "application_url" {
  description = "Default URL used to access the ALB."

  value = var.enable_https ? (
    "https://${aws_lb.this.dns_name}"
  ) : (
    "http://${aws_lb.this.dns_name}"
  )
}
```

The most important output for Phase 7 is:

```hcl
module.alb.target_group_arn
```

The Auto Scaling Group will use this output to register its EC2 instances with the ALB target group.

---

# 10. Add root variables

Add the following to the root `variables.tf`.

```hcl
variable "alb_internal" {
  description = "Whether the Application Load Balancer is internal."
  type        = bool
  default     = false
}

variable "alb_enable_http" {
  description = "Enable the ALB HTTP listener."
  type        = bool
  default     = true
}

variable "alb_enable_https" {
  description = "Enable the ALB HTTPS listener."
  type        = bool
  default     = false
}

variable "alb_certificate_arn" {
  description = "ACM certificate ARN used for HTTPS."
  type        = string
  default     = null
  nullable    = true
}

variable "alb_http_redirect_to_https" {
  description = "Redirect ALB HTTP requests to HTTPS."
  type        = bool
  default     = false
}

variable "alb_health_check_path" {
  description = "Application health-check endpoint."
  type        = string
  default     = "/health"
}

variable "alb_health_check_matcher" {
  description = "HTTP status codes considered healthy."
  type        = string
  default     = "200-399"
}

variable "alb_health_check_interval" {
  description = "Seconds between ALB health checks."
  type        = number
  default     = 30
}

variable "alb_health_check_timeout" {
  description = "Health-check timeout in seconds."
  type        = number
  default     = 5
}

variable "alb_healthy_threshold" {
  description = "Successful checks required for healthy status."
  type        = number
  default     = 2
}

variable "alb_unhealthy_threshold" {
  description = "Failed checks required for unhealthy status."
  type        = number
  default     = 2
}

variable "alb_deregistration_delay" {
  description = "Target deregistration delay in seconds."
  type        = number
  default     = 30
}

variable "alb_enable_deletion_protection" {
  description = "Enable ALB deletion protection."
  type        = bool
  default     = false
}
```

You should already have:

```hcl
variable "application_port" {
  description = "Port used by the application."
  type        = number
  default     = 8080
}
```

Do not declare it a second time.

---

# 11. Call the ALB module

Add this block to the root `main.tf` after the security module:

```hcl
module "alb" {
  source = "./modules/alb"

  name        = var.project_name
  environment = var.environment

  vpc_id = module.network.vpc_id

  public_subnet_ids = toset(
    values(module.network.public_subnet_ids)
  )

  security_group_ids = toset([
    module.security.alb_security_group_id
  ])

  internal = var.alb_internal

  application_port = var.application_port
  target_protocol  = "HTTP"
  target_type      = "instance"

  enable_http           = var.alb_enable_http
  enable_https          = var.alb_enable_https
  certificate_arn       = var.alb_certificate_arn
  http_redirect_to_https = var.alb_http_redirect_to_https

  health_check_path    = var.alb_health_check_path
  health_check_matcher = var.alb_health_check_matcher

  health_check_interval = var.alb_health_check_interval
  health_check_timeout  = var.alb_health_check_timeout

  healthy_threshold   = var.alb_healthy_threshold
  unhealthy_threshold = var.alb_unhealthy_threshold

  deregistration_delay = var.alb_deregistration_delay

  enable_deletion_protection = var.alb_enable_deletion_protection

  common_tags = local.common_tags
}
```

## Dependency flow

```text
Network module
   |
   | VPC ID and public subnet IDs
   v
ALB module

Security module
   |
   | ALB security group ID
   v
ALB module
```

Terraform automatically infers these dependencies from:

```hcl
vpc_id = module.network.vpc_id
```

and:

```hcl
security_group_ids = toset([
  module.security.alb_security_group_id
])
```

No explicit `depends_on` is required.

---

# 12. Development values

Add these values to `terraform.tfvars`:

```hcl
alb_internal = false

alb_enable_http  = true
alb_enable_https = false

alb_certificate_arn        = null
alb_http_redirect_to_https = false

alb_health_check_path     = "/health"
alb_health_check_matcher  = "200-399"
alb_health_check_interval = 30
alb_health_check_timeout  = 5

alb_healthy_threshold   = 2
alb_unhealthy_threshold = 2

alb_deregistration_delay = 30

alb_enable_deletion_protection = false
```

For now, use:

```hcl
alb_enable_http  = true
alb_enable_https = false
```

We do not yet have:

* An ACM certificate
* A domain name
* A Route 53 record

---

# 13. Temporary health-check choice

Your application does not exist yet, so there is nothing listening on port `8080`.

The target group can still be created, but it will initially contain no targets:

```text
Target group
  Registered targets: 0
```

In Phase 7, the EC2 user-data script will create an application endpoint such as:

```text
/health
```

That endpoint must return a success code included in:

```hcl
health_check_matcher = "200-399"
```

A target will remain unhealthy when the health-check path does not exist, times out, or returns a response code outside the configured success matcher. ([AWS Documentation][4])

---

# 14. Root outputs

Add these to root `outputs.tf`:

```hcl
output "alb_dns_name" {
  description = "DNS name of the Application Load Balancer."
  value       = module.alb.load_balancer_dns_name
}

output "alb_arn" {
  description = "ARN of the Application Load Balancer."
  value       = module.alb.load_balancer_arn
}

output "alb_target_group_arn" {
  description = "ARN of the ALB target group."
  value       = module.alb.target_group_arn
}

output "alb_http_listener_arn" {
  description = "ARN of the HTTP listener."
  value       = module.alb.http_listener_arn
}

output "alb_https_listener_arn" {
  description = "ARN of the HTTPS listener."
  value       = module.alb.https_listener_arn
}

output "application_url" {
  description = "Default application URL."
  value       = module.alb.application_url
}
```

---

# 15. Initialize and validate

Because a new local module was added:

```powershell
terraform init
terraform fmt -recursive
terraform validate
```

Expected:

```text
Success! The configuration is valid.
```

---

# 16. Create a saved plan

```powershell
terraform plan -out=alb.tfplan
```

Review it:

```powershell
terraform show alb.tfplan
```

With HTTP enabled and HTTPS disabled, the plan should add approximately:

```text
1 Application Load Balancer
1 Target Group
1 HTTP Listener
```

Expected summary:

```text
Plan: 3 to add, 0 to change, 0 to destroy.
```

The exact count can differ if Terraform also detects unrelated changes in existing modules.

---

# 17. Apply the plan

```powershell
terraform apply alb.tfplan
```

The ALB is a chargeable AWS resource. Destroy learning infrastructure when it is no longer needed.

---

# 18. Verify using Terraform

Display outputs:

```powershell
terraform output
```

Get the ALB DNS name:

```powershell
terraform output -raw alb_dns_name
```

Get the application URL:

```powershell
terraform output -raw application_url
```

List ALB resources in the Terraform state:

```powershell
terraform state list | Select-String "module.alb"
```

Expected resources:

```text
module.alb.aws_lb.this
module.alb.aws_lb_target_group.application
module.alb.aws_lb_listener.http[0]
```

Inspect the target group:

```powershell
terraform state show module.alb.aws_lb_target_group.application
```

---

# 19. Verify using AWS CLI

## Load balancer

```powershell
aws elbv2 describe-load-balancers `
  --names "terraform-associate-dev-alb" `
  --profile terraform-project `
  --region ap-south-1 `
  --output table
```

If your project name differs, first obtain the actual ALB name:

```powershell
terraform output
```

## Target group

```powershell
$TargetGroupArn = terraform output -raw alb_target_group_arn

aws elbv2 describe-target-groups `
  --target-group-arns $TargetGroupArn `
  --profile terraform-project `
  --region ap-south-1 `
  --output table
```

## Registered targets

```powershell
aws elbv2 describe-target-health `
  --target-group-arn $TargetGroupArn `
  --profile terraform-project `
  --region ap-south-1 `
  --output table
```

At this phase, an empty target list is expected.

---

# 20. Verify in AWS Console

Navigate to:

```text
AWS Console
  -> EC2
  -> Load Balancing
  -> Load Balancers
```

Verify:

```text
Type:               application
Scheme:             internet-facing
IP address type:    IPv4
Availability Zones: At least two
State:              Active
Security group:     ALB security group
```

Then navigate to:

```text
EC2
  -> Load Balancing
  -> Target Groups
```

Verify:

```text
Protocol:           HTTP
Port:               8080
Target type:        Instance
Health-check path:  /health
Registered targets: 0
```

Then check:

```text
Load Balancer
  -> Listeners and rules
```

Expected:

```text
HTTP : 80
  -> Forward to application target group
```

---

# 21. Test the ALB

Run:

```powershell
$AlbUrl = terraform output -raw application_url

Invoke-WebRequest $AlbUrl
```

At this phase, you will likely receive:

```text
HTTP 503 Service Unavailable
```

That is expected.

Why?

```text
ALB exists
    |
Target group exists
    |
Registered targets = 0
    |
No healthy target available
    |
503 response
```

This does not mean the ALB deployment failed. It means the ALB currently has no healthy application servers.

---

# 22. Production HTTPS configuration

Later, after creating an ACM certificate, change:

```hcl
alb_enable_http  = true
alb_enable_https = true

alb_certificate_arn = "arn:aws:acm:ap-south-1:123456789012:certificate/..."

alb_http_redirect_to_https = true
```

Traffic flow becomes:

```text
Client
  |
HTTP : 80
  |
301 redirect
  |
HTTPS : 443
  |
Target Group : 8080
```

Do not enable HTTPS without providing an ACM certificate ARN.

---

# 23. Common errors

## Error: subnets belong to only one Availability Zone

Cause:

```text
ALB received fewer than two appropriately distributed public subnets.
```

Verify:

```powershell
terraform output public_subnet_ids
terraform output availability_zones
```

The subnets should belong to different Availability Zones.

---

## ALB cannot be reached

Check:

```text
1. ALB uses public subnets.
2. Public subnet route table has 0.0.0.0/0 -> Internet Gateway.
3. ALB security group allows port 80.
4. ALB state is Active.
```

An internet-facing ALB attached to private subnets will not be reachable from internet clients. ([AWS Documentation][5])

---

## Target remains unhealthy later

Check:

```text
1. Application is listening on port 8080.
2. /health exists.
3. /health returns an accepted status code.
4. App security group allows 8080 from the ALB security group.
5. ALB security group allows outbound 8080.
6. EC2 instance is registered with the target group.
```

AWS specifically recommends allowing the target security group to accept the application and health-check traffic from the ALB security group. ([AWS Documentation][2])

---

## Certificate error

Example:

```text
A certificate must be specified for HTTPS listeners
```

Fix:

```hcl
alb_enable_https  = false
alb_certificate_arn = null
```

until an ACM certificate exists.

---

# 24. Notebook notes

```text
Topic: Application Load Balancer Module

Purpose
-------
Distribute incoming HTTP/HTTPS requests across healthy application targets.

Resources
---------
aws_lb
aws_lb_target_group
aws_lb_listener

ALB
---
- Deployed across public subnets
- Uses ALB security group
- Internet-facing for this project
- Requires at least two public subnets

Target Group
------------
- Protocol: HTTP
- Port: 8080
- Target type: instance
- Health path: /health
- Contains EC2 instances from the Auto Scaling Group

Listener
--------
HTTP 80:
- Forward to target group, or
- Redirect to HTTPS

HTTPS 443:
- Requires ACM certificate
- Forwards to target group

Important Output
----------------
module.alb.target_group_arn

Phase 7 usage
-------------
Auto Scaling Group:
target_group_arns = [
  module.alb.target_group_arn
]
```

---

# 25. Terraform Associate 004 points

Remember these relationships:

```text
aws_lb
  -> Creates the load balancer

aws_lb_target_group
  -> Defines where traffic is forwarded

aws_lb_listener
  -> Accepts traffic on port 80 or 443

Health check
  -> Determines whether targets receive traffic

Target group ARN
  -> Passed to the Auto Scaling Group
```

Important Terraform concepts used:

* Child modules
* Module inputs and outputs
* Implicit dependencies
* Conditional resources using `count`
* Dynamic nested blocks
* Preconditions
* Variable validation
* `try()`
* `toset()` and `tolist()`
* Saved execution plans

---

# Phase completion checklist

```text
[ ] modules/alb directory created
[ ] ALB module files added
[ ] Root variables added
[ ] ALB module called from root main.tf
[ ] terraform.tfvars updated
[ ] Root outputs added
[ ] terraform init successful
[ ] terraform fmt -recursive successful
[ ] terraform validate successful
[ ] Saved plan reviewed
[ ] ALB applied
[ ] ALB state is Active
[ ] Target group exists
[ ] HTTP listener exists
[ ] Target group currently has zero targets
[ ] ALB URL returns 503 because Phase 7 is not deployed
```

The next phase will use:

```hcl
module.alb.target_group_arn
module.iam.instance_profile_name
module.network.private_subnet_ids
module.security.application_security_group_id
```
