variable "project_name" {
  description = "Name of the project."
  type        = string
}

variable "environment" {
  description = "Deployment environment."
  type        = string
}

variable "aws_region" {
  description = "AWS region used for deployment."
  type        = string
  default     = "ap-south-1"
}

variable "vpc_cidr" {
  description = "CIDR block assigned to the VPC."
  type        = string
  default     = "10.0.0.0/16"
}

variable "availability_zone_count" {
  description = "Number of Availability Zones."
  type        = number
  default     = 2
}

variable "enable_nat_gateway" {
  description = "Whether to create NAT Gateway resources."
  type        = bool
  default     = true
}

variable "single_nat_gateway" {
  description = "Whether all private subnets should share one NAT Gateway."
  type        = bool
  default     = true
}

variable "owner" {
  description = "Team or individual responsible for the infrastructure."
  type        = string
  default     = "DevOps"
}

variable "cost_center" {
  description = "Cost allocation identifier."
  type        = string
  default     = "learning"
}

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