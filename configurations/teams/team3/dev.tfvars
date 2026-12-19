# Cost-conscious starter configuration. Review AWS charges before applying.
team_name        = "team3"
environment      = "dev"
aws_region       = "ap-southeast-2"
s3_bucket_prefix = "tf-lab-team3"

vpc_id        = "vpc-03723282d92d87662"
ec2_subnet_id = "subnet-00ccf19201e2d788e"
rds_subnet_ids = [
  "subnet-00ccf19201e2d788e",
  "subnet-0f7ae556b82f38d2c"
]

# One EC2 instance in one pool.
ec2_pools = {
  app = {
    quantity            = 2
    instance_type       = "t3.micro"
    root_volume_size_gb = 8
    monitoring          = false
  }
}

# One MySQL RDS instance in one pool.
rds_pools = {
  mysql = {
    quantity                  = 1
    db_name                   = "team3app"
    username                  = "adminuser"
    engine                    = "mysql"
    instance_class            = "db.t3.micro"
    allocated_storage_gb      = 20
    backup_retention_period   = 0
    multi_az                  = false
    publicly_accessible       = false
    skip_final_snapshot       = true
  }
}

# One private S3 bucket in one pool.
s3_pools = {
  appdata = {
    quantity      = 1
    versioning    = false
    encryption    = "AES256"
    force_destroy = false
  }
}
