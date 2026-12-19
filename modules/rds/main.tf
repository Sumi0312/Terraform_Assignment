resource "aws_db_instance" "this" {
  identifier = var.identifier

  engine         = var.engine
  engine_version = var.engine_version
  instance_class = var.instance_class
  db_name        = var.db_name
  username       = var.username
  password       = var.password
  port           = var.port

  allocated_storage     = var.allocated_storage_gb
  storage_type          = var.storage_type
  storage_encrypted     = true
  db_subnet_group_name  = var.subnet_group_name
  vpc_security_group_ids = [var.security_group_id]
  publicly_accessible   = var.publicly_accessible
  multi_az              = var.multi_az

  backup_retention_period    = var.backup_retention_period
  deletion_protection        = var.deletion_protection
  skip_final_snapshot        = var.skip_final_snapshot
  final_snapshot_identifier = var.skip_final_snapshot ? null : "${var.identifier}-final"
  apply_immediately          = true
  auto_minor_version_upgrade = true

  lifecycle {
    precondition {
      condition     = length(var.password) >= 16 && length(var.password) <= 41
      error_message = "Set TF_VAR_db_password to a 16-41 character password before planning/applying RDS."
    }
  }

  tags = merge(var.tags, { Name = var.identifier })
}
