team_name        = "demo-team"
environment      = "dev"
aws_region       = "ap-southeast-2"
s3_bucket_prefix = "tf-lab-demo"

vpc_id        = "vpc-03723282d92d87662"
ec2_subnet_id = "subnet-00ccf19201e2d788e"
rds_subnet_ids = [
  "subnet-00ccf19201e2d788e",
  "subnet-0f7ae556b82f38d2c"
]

# One EC2 instance.
ec2_pools = {
  app = {
    quantity = 1
  }
}

# No databases or buckets for this EC2-only example.
rds_pools = {}
s3_pools  = {}
