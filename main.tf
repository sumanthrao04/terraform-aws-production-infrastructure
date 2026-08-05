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

  common_tags = {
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
  common_tags = local.common_tags
}

module "security" {
  source = "./modules/security"

  name        = var.project_name
  environment = var.environment

  vpc_id = module.network.vpc_id

  application_port = var.application_port
  database_port    = var.database_port

  alb_ingress_cidr_blocks = var.alb_ingress_cidr_blocks

  enable_http  = var.enable_http
  enable_https = var.enable_https

  enable_ssh             = var.enable_ssh
  ssh_ingress_cidr_blocks = var.ssh_ingress_cidr_blocks

  common_tags = local.common_tags
}


module "iam" {

  source = "./modules/iam"

  name = var.project_name

  environment = var.environment

  common_tags = local.common_tags

}