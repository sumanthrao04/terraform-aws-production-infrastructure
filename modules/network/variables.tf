variable "name" {
    description = "Base name used for networking resources."
    type = string

    validation {
      condition = length(trimspace(var.name))>=3
      error_message = "value must be at least 3 characters long"
    }
  
}

variable "environment" {
    description = "Deployment environment."
    type = string

    validation {
      condition = contains(["dev","uat","prod","staging","qa"], lower(var.environment))
      error_message = "Environment must be dev, qa, uat, staging, or prod."
    }
}


variable "vpc_cidr" {

    description = "IPv4 CIDR block assigned to the VPC."
    type = string

    validation {
      condition = can(cidrnetmask(var.vpc_cidr))
      error_message = "vpc_cidr must be a valid IPv4 CIDR block."
    }
}

variable "availability_zone_count" {
  description = "Number of Availability Zones in which to create subnets."
  type = number
  
  validation {
    condition = (var.availability_zone_count >=2 
    && var.availability_zone_count <= 3)
    error_message = "availability_zone_count must be between 2 and 3."
  }


}

variable "subnet_new_bits" {
  description = "value"
  type  =number
  default = 8

validation {
  condition = (var.subnet_new_bits >= 4 && var.subnet_new_bits <= 12)
  error_message = "subnet_new_bits must be between 4 and 12."
}
  
}   

variable "public_subnet_start_index" {
  
  description = "Starting subnet number for generated public subnet CIDRs."
  type = number
  default = 0
}

variable "private_subnet_start_index" {
  
  description = "vStarting subnet number for generated private subnet CIDRs."
  type = number
  default = 100
}

variable "enable_nat_gateway" {
  
  description = "Whether Terraform should create NAT Gateway resources."
  type = bool
  default = true
  
}

variable "single_nat_gateway" {
  
  description = "Use one shared NAT Gateway instead of one NAT Gateway per Availability Zone."
  type = bool
  default = true
}

variable "enable_dns_support" {
  description = "Enable DNS resolution within the VPC."
  type = bool
  default = true
}

variable "enable_dns_hostnames" {
  description = "Enable DNS hostnames within the VPC."
  type = bool
  default = true
}

variable "common_tags" {
  description = "Tags applied to all resources created by this module."
  type = map(string)
  default = {}
  }


 variable "map_public_ip_on_launch_public_subnets" {
  description = "Whether to assign a public IP address to instances launched in the public subnets."
  type = bool
  default = true
 }

 variable "map_public_ip_on_launch_private_subnets" {
  description = "Whether to assign a public IP address to instances launched in the public subnets."
  type = bool
  default = true
 }

 