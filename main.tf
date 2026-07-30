data "aws_caller_identity" "current" {}

data "aws_region" "current" {}

output "aws_account_id" {
  value = data.aws_caller_identity.current.account_id
}

output "aws_identity_arn" {
  value = data.aws_caller_identity.current.arn
}

output "aws_region" {
  value = data.aws_region.current.region
}

locals{

  comman_tags = {
    Project     = var.project_name
    Environment = var.environment
    Owner       = var.owner
    CostCenter  = var.cost_center
    ManagedBy   = "Terraform"
    Repository  = "terraform-aws-production-infrastructure"
  }
}

module "network" {
 source="./modules/network"

  name = var.project_name
  environment = var.environment
  vpc_cidr = var.vpc_cidr
  availability_zone_count = var.availability_zone_count
  enable_nat_gateway = var.enable_nat_gateway
  single_nat_gateway = var.single_nat_gateway
  common_tags = local.comman_tags
}