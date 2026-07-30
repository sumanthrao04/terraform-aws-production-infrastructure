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