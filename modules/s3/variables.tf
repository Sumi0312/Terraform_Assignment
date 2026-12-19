variable "bucket_name" { type = string }
variable "versioning" { type = bool }
variable "encryption" { type = string }
variable "kms_key_arn" {
  type    = string
  default = null
}
variable "lifecycle_expiration_days" {
  type    = number
  default = null
}
variable "force_destroy" { type = bool }
variable "tags" { type = map(string) }
