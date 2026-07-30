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
      cide_block        = cidrsubnet(var.vpc_cidr,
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
