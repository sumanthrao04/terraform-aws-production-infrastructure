output "vpc_id" {
  value= aws_vpc.this.id
}

output "vpc_arn"{
  value= aws_vpc.this.arn
}

output "vpc_cidr_block" {
  description = "CIDR block assigned to the VPC."
  value       = aws_vpc.this.cidr_block
}

output "availability_zones" {
  description = "Availability Zones used by the module."
  value       = local.selected_availability_zones
}

output "public_subnet_ids" {
  description = "Map of Availability Zone names to public subnet IDs."

  value = {
    for availability_zone, subnet in aws_subnet.public :
    availability_zone => subnet.id
  }
}

output "private_subnet_ids" {
  description = "Map of Availability Zone names to private subnet IDs."

  value = {
    for availability_zone, subnet in aws_subnet.private :
    availability_zone => subnet.id
  }
}

output "public_subnet_cidr_blocks" {
  description = "Map of Availability Zone names to public subnet CIDRs."

  value = {
    for availability_zone, subnet in aws_subnet.public :
    availability_zone => subnet.cidr_block
  }
}

output "private_subnet_cidr_blocks" {
  description = "Map of Availability Zone names to private subnet CIDRs."

  value = {
    for availability_zone, subnet in aws_subnet.private :
    availability_zone => subnet.cidr_block
  }
}

output "internet_gateway_id" {
  description = "ID of the Internet Gateway."
  value       = aws_internet_gateway.this.id
}

output "nat_gateway_ids" {
  description = "Map of Availability Zones to NAT Gateway IDs."

  value = {
    for availability_zone, gateway in aws_nat_gateway.this :
    availability_zone => gateway.id
  }
}

output "public_route_table_id" {
  description = "ID of the shared public route table."
  value       = aws_route_table.public.id
}

output "private_route_table_ids" {
  description = "Map of Availability Zones to private route table IDs."

  value = {
    for availability_zone, route_table in aws_route_table.private :
    availability_zone => route_table.id
  }
}