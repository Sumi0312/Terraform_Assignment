variable "enable_provisioning" {
  description = "Safety switch. The plan/apply scripts set this explicitly."
  type        = bool
  default     = false
}

variable "team_name" {
  description = "Short lowercase team identifier used in names and tags."
  type        = string
  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9-]{1,19}$", var.team_name))
    error_message = "team_name must be 2-20 lowercase letters, numbers or hyphens."
  }
}

variable "environment" {
  description = "Environment identifier, for example dev, test or prod."
  type        = string
  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9-]{1,9}$", var.environment))
    error_message = "environment must be 2-10 lowercase letters, numbers or hyphens."
  }
}

variable "aws_region" {
  description = "AWS Region used by this deployment."
  type        = string
  default     = "ap-southeast-2"
}

variable "vpc_id" {
  description = "Existing VPC ID. This project does not create networking."
  type        = string
  validation {
    condition     = can(regex("^vpc-[0-9a-f]+$", var.vpc_id))
    error_message = "Set vpc_id to an existing VPC ID."
  }
}

variable "ec2_subnet_id" {
  description = "Default existing subnet for EC2 instances; an EC2 pool can override it."
  type        = string
  validation {
    condition     = can(regex("^subnet-[0-9a-f]+$", var.ec2_subnet_id))
    error_message = "Set ec2_subnet_id to an existing subnet ID."
  }
}

variable "rds_subnet_ids" {
  description = "At least two subnet IDs in different AZs when one or more RDS instances are configured."
  type        = list(string)
  default     = []
  validation {
    condition = length(var.rds_subnet_ids) == 0 || (
      length(var.rds_subnet_ids) >= 2 &&
      alltrue([for id in var.rds_subnet_ids : can(regex("^subnet-[0-9a-f]+$", id))])
    )
    error_message = "When supplied, rds_subnet_ids must contain at least two valid subnet IDs in different AZs."
  }
}

variable "s3_bucket_prefix" {
  description = "Lowercase prefix used to generate globally unique bucket names."
  type        = string
  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9-]{1,10}[a-z0-9]$", var.s3_bucket_prefix))
    error_message = "s3_bucket_prefix must be 3-12 lowercase letters, numbers or hyphens and cannot start/end with a hyphen."
  }
}

variable "ec2_pools" {
  description = "EC2 instance pools. Each pool defines one configuration and a quantity to generate."
  type = map(object({
    quantity                    = number
    instance_type               = optional(string, "t3.micro")
    root_volume_size_gb         = optional(number, 8)
    root_volume_type            = optional(string, "gp3")
    subnet_id                   = optional(string)
    monitoring                  = optional(bool, false)
    associate_public_ip_address = optional(bool, false)
  }))
  default = {}
  validation {
    condition = alltrue([
      for pool_name, pool in var.ec2_pools :
      can(regex("^[a-z0-9][a-z0-9-]{1,18}[a-z0-9]$", pool_name)) &&
      pool.quantity >= 1 && pool.quantity <= 50 &&
      pool.quantity == floor(pool.quantity) &&
      contains(["t3.micro", "t3.small", "t3.medium"], pool.instance_type) &&
      pool.root_volume_size_gb >= 8 && pool.root_volume_size_gb <= 50 &&
      pool.root_volume_size_gb == floor(pool.root_volume_size_gb) &&
      pool.root_volume_type == "gp3" &&
      (pool.subnet_id == null || can(regex("^subnet-[0-9a-f]+$", pool.subnet_id)))
    ]) && sum(concat([0], [for pool in values(var.ec2_pools) : pool.quantity])) <= 50
    error_message = "EC2 pools: names must be 3-20 lowercase letters/numbers/hyphens; quantities must be whole numbers from 1-50; total EC2 quantity is capped at 50; types are t3.micro/t3.small/t3.medium; gp3 volumes are 8-50 GiB."
  }
}

variable "rds_pools" {
  description = "RDS instance pools. Each pool defines one database configuration and a quantity to generate."
  type = map(object({
    quantity                  = number
    db_name                   = string
    username                  = string
    engine                    = optional(string, "mysql")
    engine_version            = optional(string)
    port                      = optional(number)
    instance_class            = optional(string, "db.t3.micro")
    allocated_storage_gb      = optional(number, 20)
    storage_type              = optional(string, "gp3")
    backup_retention_period   = optional(number, 0)
    multi_az                  = optional(bool, false)
    deletion_protection       = optional(bool, false)
    publicly_accessible       = optional(bool, false)
    skip_final_snapshot       = optional(bool, true)
  }))
  default = {}
  validation {
    condition = alltrue([
      for pool_name, pool in var.rds_pools :
      can(regex("^[a-z0-9][a-z0-9-]{1,18}[a-z0-9]$", pool_name)) &&
      pool.quantity >= 1 && pool.quantity <= 5 &&
      pool.quantity == floor(pool.quantity) &&
      can(regex("^[a-z][a-z0-9_]{0,62}$", pool.db_name)) &&
      can(regex("^[a-z][a-z0-9_]{0,15}$", pool.username)) &&
      contains(["mysql", "postgres", "mariadb"], pool.engine) &&
      contains(["db.t3.micro", "db.t3.small"], pool.instance_class) &&
      pool.allocated_storage_gb >= 20 && pool.allocated_storage_gb <= 50 &&
      pool.allocated_storage_gb == floor(pool.allocated_storage_gb) &&
      pool.storage_type == "gp3" &&
      pool.backup_retention_period >= 0 && pool.backup_retention_period <= 7 &&
      pool.backup_retention_period == floor(pool.backup_retention_period) &&
      (pool.port == null || (pool.port >= 1 && pool.port <= 65535 && pool.port == floor(pool.port)))
    ]) && sum(concat([0], [for pool in values(var.rds_pools) : pool.quantity])) <= 5
    error_message = "RDS pools: names must be 3-20 lowercase letters/numbers/hyphens; quantities are whole numbers; total RDS quantity is capped at 5; valid engines are mysql/postgres/mariadb; classes are db.t3.micro/db.t3.small; gp3 storage is 20-50 GiB; backups are 0-7 days."
  }
}

variable "s3_pools" {
  description = "S3 bucket pools. Each pool defines one bucket configuration and a quantity to generate."
  type = map(object({
    quantity                  = number
    versioning                = optional(bool, false)
    encryption                = optional(string, "AES256")
    kms_key_arn               = optional(string)
    lifecycle_expiration_days = optional(number)
    force_destroy             = optional(bool, false)
  }))
  default = {}
  validation {
    condition = alltrue([
      for pool_name, pool in var.s3_pools :
      can(regex("^[a-z0-9][a-z0-9-]{1,6}[a-z0-9]$", pool_name)) &&
      pool.quantity >= 1 && pool.quantity <= 10 &&
      pool.quantity == floor(pool.quantity) &&
      contains(["AES256", "aws:kms"], pool.encryption) &&
      (pool.encryption != "aws:kms" || (pool.kms_key_arn != null && can(regex("^arn:[^:]+:kms:[^:]+:[0-9]{12}:key/.+$", pool.kms_key_arn)))) &&
      (pool.lifecycle_expiration_days == null || (pool.lifecycle_expiration_days >= 1 && pool.lifecycle_expiration_days <= 3650 && pool.lifecycle_expiration_days == floor(pool.lifecycle_expiration_days)))
    ]) && sum(concat([0], [for pool in values(var.s3_pools) : pool.quantity])) <= 10
    error_message = "S3 pools: names must be 3-8 lowercase letters/numbers/hyphens; quantities are whole numbers; total bucket quantity is capped at 10; encryption must be AES256 or aws:kms (with a KMS key ARN); lifecycle expiry must be 1-3650 whole days."
  }
}

variable "db_password" {
  description = "Shared RDS master password for databases in this team/environment, supplied through TF_VAR_db_password. Never put it in tfvars."
  type        = string
  sensitive   = true
  default     = ""
}
