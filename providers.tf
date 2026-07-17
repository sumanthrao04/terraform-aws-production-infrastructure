provider "aws" {
  region  = "ap-south-1"

  default_tags {
    tags = {
      Project   = "terraform-associate-004"
      ManagedBy = "Terraform"
    }
  }
}
