output "vpc_id" {
  description = "ID of the deployed VPC."
  value       = module.network.vpc_id
}

output "availability_zones" {
  description = "Availability Zones selected for the VPC."
  value       = module.network.availability_zones
}

output "public_subnet_ids" {
  description = "Public subnet IDs by Availability Zone."
  value       = module.network.public_subnet_ids
}

output "private_subnet_ids" {
  description = "Private subnet IDs by Availability Zone."
  value       = module.network.private_subnet_ids
}

output "public_subnet_cidr_blocks" {
  description = "Public subnet CIDRs by Availability Zone."
  value       = module.network.public_subnet_cidr_blocks
}

output "private_subnet_cidr_blocks" {
  description = "Private subnet CIDRs by Availability Zone."
  value       = module.network.private_subnet_cidr_blocks
}

output "nat_gateway_ids" {
  description = "NAT Gateway IDs."
  value       = module.network.nat_gateway_ids
}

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

output "instance_profile" {

  value = module.iam.instance_profile_name

}