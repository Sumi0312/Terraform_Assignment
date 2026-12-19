output "aws_account_id" {
  description = "AWS account ID used for this deployment."
  value       = data.aws_caller_identity.current.account_id
}

output "ec2_instances" {
  description = "EC2 instances keyed by generated pool-and-index names, for example standard-01."
  value = {
    for key, instance in module.ec2 : key => {
      id            = instance.id
      private_ip    = instance.private_ip
      instance_type = instance.instance_type
    }
  }
}

output "rds_instances" {
  description = "RDS DB instances keyed by generated pool-and-index names, for example mysql-01."
  value = {
    for key, database in module.rds : key => {
      identifier = database.identifier
      endpoint   = database.endpoint
      port       = database.port
      engine     = database.engine
    }
  }
}

output "s3_buckets" {
  description = "S3 buckets keyed by generated pool-and-index names, for example appdata-01."
  value = {
    for key, bucket in module.s3 : key => {
      name = bucket.bucket_name
      arn  = bucket.bucket_arn
    }
  }
}

output "ec2_pool_summary" {
  description = "Configured EC2 pool quantities and compute settings."
  value = {
    for pool_name, pool in local.active_ec2_pools : pool_name => {
      quantity      = pool.quantity
      instance_type = pool.instance_type
    }
  }
}

output "rds_pool_summary" {
  description = "Configured RDS pool quantities and database settings."
  value = {
    for pool_name, pool in local.active_rds_pools : pool_name => {
      quantity       = pool.quantity
      engine         = pool.engine
      instance_class = pool.instance_class
    }
  }
}

output "s3_pool_summary" {
  description = "Configured S3 pool quantities and bucket settings."
  value = {
    for pool_name, pool in local.active_s3_pools : pool_name => {
      quantity   = pool.quantity
      encryption = pool.encryption
      versioning = pool.versioning
    }
  }
}
