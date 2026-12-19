locals {
  name_prefix = "${var.team_name}-${var.environment}"
  common_tags = {
    Team        = var.team_name
    Environment = var.environment
    ManagedBy   = "Terraform"
    Project     = "free-tier-multiteam-learning"
  }

  active_ec2_pools = var.enable_provisioning ? var.ec2_pools : {}
  active_rds_pools = var.enable_provisioning ? var.rds_pools : {}
  active_s3_pools  = var.enable_provisioning ? var.s3_pools : {}

  # Expand each EC2 pool into independently addressed module instances.
  # Raising quantity appends numbered instances; lowering quantity removes the highest indexes.
  generated_ec2_instances = {
    for instance in flatten([
      for pool_name, pool in local.active_ec2_pools : [
        for index in range(pool.quantity) : {
          key = "${pool_name}-${format("%02d", index + 1)}"
          value = {
            pool_name                   = pool_name
            pool_index                  = index + 1
            instance_type               = pool.instance_type
            root_volume_size_gb         = pool.root_volume_size_gb
            root_volume_type            = pool.root_volume_type
            subnet_id                   = pool.subnet_id
            monitoring                  = pool.monitoring
            associate_public_ip_address = pool.associate_public_ip_address
          }
        }
      ]
    ]) : instance.key => instance.value
  }

  # Expand each RDS pool into separately managed RDS DB instances.
  generated_rds_instances = {
    for database in flatten([
      for pool_name, pool in local.active_rds_pools : [
        for index in range(pool.quantity) : {
          key = "${pool_name}-${format("%02d", index + 1)}"
          value = {
            pool_name                 = pool_name
            pool_index                = index + 1
            db_name                   = pool.db_name
            username                  = pool.username
            engine                    = pool.engine
            engine_version            = pool.engine_version
            port                      = pool.port
            instance_class            = pool.instance_class
            allocated_storage_gb      = pool.allocated_storage_gb
            storage_type              = pool.storage_type
            backup_retention_period   = pool.backup_retention_period
            multi_az                  = pool.multi_az
            deletion_protection       = pool.deletion_protection
            publicly_accessible       = pool.publicly_accessible
            skip_final_snapshot       = pool.skip_final_snapshot
          }
        }
      ]
    ]) : database.key => database.value
  }

  # Expand each S3 pool into separately named buckets.
  generated_s3_buckets = {
    for bucket in flatten([
      for pool_name, pool in local.active_s3_pools : [
        for index in range(pool.quantity) : {
          key = "${pool_name}-${format("%02d", index + 1)}"
          value = {
            pool_name                 = pool_name
            pool_index                = index + 1
            versioning                = pool.versioning
            encryption                = pool.encryption
            kms_key_arn               = pool.kms_key_arn
            lifecycle_expiration_days = pool.lifecycle_expiration_days
            force_destroy             = pool.force_destroy
          }
        }
      ]
    ]) : bucket.key => bucket.value
  }

  rds_ports = toset([
    for db in values(local.generated_rds_instances) :
    tostring(db.port == null ? (db.engine == "postgres" ? 5432 : 3306) : db.port)
  ])

  s3_bucket_names = {
    for key in keys(local.generated_s3_buckets) :
    key => lower("${var.s3_bucket_prefix}-${data.aws_caller_identity.current.account_id}-${var.aws_region}-${key}")
  }
}

resource "aws_security_group" "ec2" {
  count       = length(local.generated_ec2_instances) > 0 ? 1 : 0
  name        = "${local.name_prefix}-ec2-sg"
  description = "Outbound-only security group for this team EC2 instances."
  vpc_id      = var.vpc_id

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(local.common_tags, { Name = "${local.name_prefix}-ec2-sg" })
}

resource "aws_security_group" "rds" {
  count       = length(local.generated_rds_instances) > 0 ? 1 : 0
  name        = "${local.name_prefix}-rds-sg"
  description = "Database access only from this team's EC2 security group."
  vpc_id      = var.vpc_id

  dynamic "ingress" {
    for_each = length(local.generated_ec2_instances) > 0 ? local.rds_ports : toset([])
    content {
      from_port       = tonumber(ingress.value)
      to_port         = tonumber(ingress.value)
      protocol        = "tcp"
      security_groups = [aws_security_group.ec2[0].id]
      description     = "Database access from this team's EC2 security group."
    }
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(local.common_tags, { Name = "${local.name_prefix}-rds-sg" })
}

resource "aws_db_subnet_group" "this" {
  count      = length(local.generated_rds_instances) > 0 ? 1 : 0
  name       = "${local.name_prefix}-db-subnets"
  subnet_ids = var.rds_subnet_ids
  tags       = merge(local.common_tags, { Name = "${local.name_prefix}-db-subnets" })

  lifecycle {
    precondition {
      condition     = length(var.rds_subnet_ids) >= 2
      error_message = "Configure at least two RDS subnets in different Availability Zones when RDS is requested."
    }
  }
}

module "ec2" {
  for_each = local.generated_ec2_instances
  source   = "../../modules/ec2"

  name                        = "${local.name_prefix}-${each.key}"
  ami_id                      = data.aws_ssm_parameter.amazon_linux_2023_x86_64.value
  instance_type               = each.value.instance_type
  root_volume_size_gb         = each.value.root_volume_size_gb
  root_volume_type            = each.value.root_volume_type
  subnet_id                   = each.value.subnet_id == null ? var.ec2_subnet_id : each.value.subnet_id
  security_group_id           = aws_security_group.ec2[0].id
  monitoring                  = each.value.monitoring
  associate_public_ip_address = each.value.associate_public_ip_address
  tags = merge(local.common_tags, {
    Pool      = each.value.pool_name
    PoolIndex = tostring(each.value.pool_index)
  })
}

module "rds" {
  for_each = local.generated_rds_instances
  source   = "../../modules/rds"

  identifier              = "${local.name_prefix}-${each.key}"
  db_name                 = each.value.db_name
  username                = each.value.username
  password                = var.db_password
  engine                  = each.value.engine
  engine_version          = each.value.engine_version
  port                    = each.value.port == null ? (each.value.engine == "postgres" ? 5432 : 3306) : each.value.port
  instance_class          = each.value.instance_class
  allocated_storage_gb    = each.value.allocated_storage_gb
  storage_type            = each.value.storage_type
  backup_retention_period = each.value.backup_retention_period
  multi_az                = each.value.multi_az
  deletion_protection     = each.value.deletion_protection
  publicly_accessible     = each.value.publicly_accessible
  skip_final_snapshot     = each.value.skip_final_snapshot
  subnet_group_name       = aws_db_subnet_group.this[0].name
  security_group_id       = aws_security_group.rds[0].id
  tags = merge(local.common_tags, {
    Pool      = each.value.pool_name
    PoolIndex = tostring(each.value.pool_index)
  })
}

module "s3" {
  for_each = local.generated_s3_buckets
  source   = "../../modules/s3"

  bucket_name               = local.s3_bucket_names[each.key]
  versioning                = each.value.versioning
  encryption                = each.value.encryption
  kms_key_arn               = each.value.kms_key_arn
  lifecycle_expiration_days = each.value.lifecycle_expiration_days
  force_destroy             = each.value.force_destroy
  tags = merge(local.common_tags, {
    Name      = local.s3_bucket_names[each.key]
    Pool      = each.value.pool_name
    PoolIndex = tostring(each.value.pool_index)
  })
}
