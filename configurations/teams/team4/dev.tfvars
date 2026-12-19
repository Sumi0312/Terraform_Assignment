team_name        = "team4"
environment      = "dev"
aws_region       = "ap-southeast-2"
s3_bucket_prefix = "tf-lab-team4"

vpc_id        = "vpc-03723282d92d87662"
ec2_subnet_id = "subnet-00ccf19201e2d788e"

# No RDS resources required for this test.
rds_subnet_ids = []

# --------------------------------------------------
# EC2 POOLS
# --------------------------------------------------

ec2_pools = {

  # Two identical EC2 instances
  standard = {
    quantity                    = 2
    instance_type               = "t3.micro"
    root_volume_size_gb         = 8
    monitoring                  = false
    associate_public_ip_address = false
  }

  # One EC2 instance with a different configuration
  compute = {
    quantity                    = 1
    instance_type               = "t3.small"
    root_volume_size_gb         = 16
    monitoring                  = false
    associate_public_ip_address = false
  }
}

# --------------------------------------------------
# RDS POOLS
# --------------------------------------------------

# Intentionally empty: NO RDS resources will be created.
rds_pools = {}

# --------------------------------------------------
# S3 POOLS
# --------------------------------------------------

s3_pools = {

  # Application data bucket
  appdata = {
    quantity      = 1
    versioning    = true
    encryption    = "AES256"
    force_destroy = false
  }

  # Logs bucket with versioning disabled
  logs = {
    quantity      = 1
    versioning    = false
    encryption    = "AES256"
    force_destroy = false
  }
}