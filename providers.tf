provider "aws" {
  region  = var.aws_region
  profile = "terraform-project"

  default_tags {
    tags = {
      Project     = var.project_name
      Environment = var.environment
      ManagedBy   = "Terraform"
      Repository  = "terraform-aws-production-infrastructure"
    }
  }
}