provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      ManagedBy   = "Terraform"
      Project     = "free-tier-multiteam-learning"
      Team        = var.team_name
      Environment = var.environment
    }
  }
}

data "aws_caller_identity" "current" {}

data "aws_ssm_parameter" "amazon_linux_2023_x86_64" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}
