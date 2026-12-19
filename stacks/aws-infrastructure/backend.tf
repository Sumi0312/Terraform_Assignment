# Local state is intentional for this laptop-based learning project.
# PowerShell scripts pass a unique path per team/environment during terraform init.
terraform {
  backend "local" {}
}
