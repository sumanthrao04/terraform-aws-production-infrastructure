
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