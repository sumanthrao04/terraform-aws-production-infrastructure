terraform {
  backend "s3" {
    bucket       = "terraform-aws-production-infrastructure"
    key          = "dev/terraform-aws-production-infrastructure.tfstate"
    region       = "us-east-1"
    use_lockfile = true
  }
}