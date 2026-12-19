team_name        = "team2"
environment      = "dev"
aws_region       = "ap-southeast-2"
s3_bucket_prefix = "tf-lab-team2"

vpc_id        = "vpc-03723282d92d87662"
ec2_subnet_id = "subnet-00ccf19201e2d788e"
rds_subnet_ids = [
  "subnet-00ccf19201e2d788e",
  "subnet-0f7ae556b82f38d2c"
]

# One EC2 instance in this pool. Increase quantity to generate more.
ec2_pools = {
  app = {
    quantity            = 1
    instance_type       = "t3.micro"
    root_volume_size_gb = 8
  }
}

# One MySQL DB instance. All instances in this pool share this DB configuration.
rds_pools = {
  mysql = {
    quantity              = 1
    db_name               = "team2db"
    username              = "adminuser"
    engine                = "mysql"
    instance_class        = "db.t3.micro"
    allocated_storage_gb  = 20
  }
}

# One private S3 bucket. The generated name ends in appdata-01.
s3_pools = {
  appdata = {
    quantity    = 1
    versioning  = false
    encryption  = "AES256"
    force_destroy = false
  }
}
