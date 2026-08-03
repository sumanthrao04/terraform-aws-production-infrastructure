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