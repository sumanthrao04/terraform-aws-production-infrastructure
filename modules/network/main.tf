data "aws_availability_zones" "available" {
  state = "available"

}

locals {
  resource_prefix = "${var.name}-${var.environment}"

  selected_availability_zones = slice(data.aws_availability_zones.available.names, 0, var.availability_zone_count)

  public_subnets = {
    for index, availabilty_zone in local.selected_availability_zones :

    avaialabilty_zone => {
      avaialabilty_zone = availabilty_zone
      cidr_block        = cidrsubnet(var.vpc_cidr,
                         var.subnet_new_bits, 
                         var.public_subnet_start_index + index)

    }

  }

  private_subnets = {
    for index, availability_zone in local.selected_availability_zones :
    availability_zone => {
      availability_zone = availability_zone

      cidr_block = cidrsubnet(
        var.vpc_cidr,
        var.subnet_new_bits,
        var.private_subnet_start_index + index
      )
    }
  }

 nat_gateway_subnets = var.enable_nat_gateway ? (
    var.single_nat_gateway
    ? {
        (local.selected_availability_zones[0]) = local.public_subnets[
          local.selected_availability_zones[0]
        ]
      }
    : local.public_subnets
  ) : {}

  tags = merge(
    var.common_tags,
    {
      Environment = lower(var.environment)
      ManagedBy   = "Terraform"
      Module      = "network"
    }
  )

}


resource "aws_vpc" "this"{

  cidr_block = var.vpc_cidr
  enable_dns_support = var.enable_dns_support
  enable_dns_hostnames = var.enable_dns_hostnames

  tags = merge(
    local.tags,
    {
      Name = "${local.resource_prefix}-vpc"
    }
  )

  lifecycle{
    precondition{
      condition=(!var.enable_dns_hostnames ||
        var.enable_dns_support)
      error_message="enable_dns_support must be true when enable_dns_hostnames is enabled."
    }
  }
}

resource "aws_internet_gateway" "this"{

  vpc_id = aws_vpc.this.id

 tags = merge(
local.tags,
{
  Name = "${local.resource_prefix}-igw"
}

 )
}

resource "aws_subnet" "public"{

for_each= local.public_subnets
vpc_id = aws_vpc.this.id
availability_zone = each.value.avaialabilty_zone
cidr_block = each.value.cidr_block
map_public_ip_on_launch = var.map_public_ip_on_launch_public_subnets
tags = merge(
    local.tags,
    {
      Name = "${local.resource_prefix}-public-${each.key}"
      Tier = "public"
    }
  )
}


resource "aws_subnet" "private" {
  for_each = local.private_subnets

  vpc_id            = aws_vpc.this.id
  availability_zone = each.value.availability_zone
  cidr_block        = each.value.cidr_block

  map_public_ip_on_launch = var.map_public_ip_on_launch_private_subnets

  tags = merge(
    local.tags,
    {
      Name = "${local.resource_prefix}-private-${each.key}"
      Tier = "private"
    }
  )
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.this.id

  tags = merge(
    local.tags,
    {
      Name = "${local.resource_prefix}-public-rt"
      Tier = "public"
    }
  )
}

resource "aws_route" "public_internet" {
  route_table_id         = aws_route_table.public.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.this.id
}

resource "aws_route_table_association" "public" {
  for_each = aws_subnet.public

  subnet_id      = each.value.id
  route_table_id = aws_route_table.public.id
}


resource "aws_eip" "nat" {
  for_each = local.nat_gateway_subnets

  domain = "vpc"

  tags = merge(
    local.tags,
    {
      Name = "${local.resource_prefix}-nat-eip-${each.key}"
    }
  )

  depends_on = [
    aws_internet_gateway.this
  ]
}

resource "aws_nat_gateway" "this" {
  for_each = local.nat_gateway_subnets

  allocation_id = aws_eip.nat[each.key].id
  subnet_id     = aws_subnet.public[each.key].id

  tags = merge(
    local.tags,
    {
      Name = "${local.resource_prefix}-nat-${each.key}"
    }
  )

  depends_on = [
    aws_internet_gateway.this
  ]
}

resource "aws_route_table" "private" {
  for_each = local.private_subnets

  vpc_id = aws_vpc.this.id

  tags = merge(
    local.tags,
    {
      Name = "${local.resource_prefix}-private-rt-${each.key}"
      Tier = "private"
    }
  )
}

resource "aws_route" "private_nat" {
  for_each = var.enable_nat_gateway ? local.private_subnets : {}

  route_table_id         = aws_route_table.private[each.key].id
  destination_cidr_block = "0.0.0.0/0"

  nat_gateway_id = aws_nat_gateway.this[
    var.single_nat_gateway
    ? local.selected_availability_zones[0]
    : each.key
  ].id
}

resource "aws_route_table_association" "private" {
  for_each = aws_subnet.private

  subnet_id      = each.value.id
  route_table_id = aws_route_table.private[each.key].id
}