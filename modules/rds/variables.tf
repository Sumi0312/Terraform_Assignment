variable "identifier" { type = string }
variable "db_name" { type = string }
variable "username" { type = string }
variable "password" {
  type      = string
  sensitive = true
}
variable "engine" { type = string }
variable "engine_version" {
  type    = string
  default = null
}
variable "port" { type = number }
variable "instance_class" { type = string }
variable "allocated_storage_gb" { type = number }
variable "storage_type" { type = string }
variable "backup_retention_period" { type = number }
variable "multi_az" { type = bool }
variable "deletion_protection" { type = bool }
variable "publicly_accessible" { type = bool }
variable "skip_final_snapshot" { type = bool }
variable "subnet_group_name" { type = string }
variable "security_group_id" { type = string }
variable "tags" { type = map(string) }
