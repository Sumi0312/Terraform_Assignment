# Terraform AWS multi-team provisioning starter

A local-first Terraform project for provisioning EC2, RDS and S3 for multiple teams from one shared root stack and reusable modules. **All three resource types use quantity-based pools.** Each pool defines a configuration once and a `quantity`; Terraform expands that pool into separately managed resources.

## Design

- Each team/environment has one `.tfvars` file and a separate local state file.
- EC2 pools generate individual EC2 instances.
- RDS pools generate individual RDS DB instances (not multiple schemas in one DB instance).
- S3 pools generate individual S3 buckets.
- Each generated resource has a stable pool/index key, for example `standard-01`, `mysql-02`, or `appdata-03`.
- Optional attributes use defaults, so teams only need to specify non-default settings.
- The project uses an existing VPC and subnets; it does not create networking, NAT Gateways, load balancers or public ingress.

## Repository layout

```text
modules/{ec2,rds,s3}/
stacks/aws-infrastructure/{main,variables,outputs,providers,versions,backend}.tf
configurations/teams/<team>/<environment>.tfvars
scripts/{plan,apply,destroy,set-db-password}.ps1
docs/{architecture,resource-pools,scaling-to-many-teams,free-tier-and-cost-guardrails}.md
```

## Configure pools

A pool represents a group of resources that share the same configuration. Add one block for each configuration class; increase `quantity` instead of repeating the resource definition.

### EC2 pools

```hcl
ec2_pools = {
  standard = {
    quantity      = 30
    instance_type = "t3.micro"
  }
  application = {
    quantity            = 15
    instance_type       = "t3.small"
    root_volume_size_gb = 20
  }
  compute = {
    quantity            = 5
    instance_type       = "t3.medium"
    root_volume_size_gb = 30
  }
}
```

This creates 50 EC2 instances through three pool definitions. Supported attributes: `quantity` (required), `instance_type` (`t3.micro` default), `root_volume_size_gb` (8 GiB default), `root_volume_type` (`gp3`), optional `subnet_id`, `monitoring` (false), and `associate_public_ip_address` (false). EC2 is capped at 50 instances per team/environment in this learning project.

### RDS pools

```hcl
rds_pools = {
  mysql = {
    quantity               = 2
    db_name                = "appdb"
    username               = "dbadmin"
    engine                 = "mysql"
    instance_class         = "db.t3.micro"
    allocated_storage_gb   = 20
    backup_retention_period = 0
  }
  postgres = {
    quantity       = 1
    db_name        = "reportdb"
    username       = "reportuser"
    engine         = "postgres"
    instance_class = "db.t3.micro"
  }
}
```

The example generates three separate RDS DB instances (two MySQL and one PostgreSQL). A pool requires `quantity`, `db_name`, and `username`. Optional attributes: `engine` (`mysql`), `engine_version`, `port` (derived from engine by default), `instance_class` (`db.t3.micro`), `allocated_storage_gb` (20), `storage_type` (`gp3`), `backup_retention_period` (0), `multi_az` (false), `deletion_protection` (false), `publicly_accessible` (false), and `skip_final_snapshot` (true).

Each RDS pool member is a **separate DB instance**, not a separate database/schema inside a shared RDS server. The pool creates identifiers like `team-dev-mysql-01`. For convenience in this learning project, all RDS instances in one team/environment share `TF_VAR_db_password`; use per-instance secrets in a production design. RDS requires at least two subnets in different AZs. RDS ingress is allowed only from the team's EC2 security group; when there are no EC2 instances, no inbound application rule is created.

### S3 pools

```hcl
s3_pools = {
  appdata = {
    quantity      = 5
    versioning    = true
    encryption    = "AES256"
    force_destroy = false
  }
  logs = {
    quantity                  = 3
    versioning                = false
    lifecycle_expiration_days = 90
  }
}
```

The example generates eight separate S3 buckets. The bucket name combines `s3_bucket_prefix`, AWS account ID, Region, and a generated key such as `appdata-01`. Optional attributes: `versioning` (false), `encryption` (`AES256` or `aws:kms`), `kms_key_arn` (required for KMS), `lifecycle_expiration_days` (unset), and `force_destroy` (false). Public access remains blocked and bucket-owner-enforced ownership is enabled. Lifecycle expiration permanently deletes eligible objects after the configured period. `force_destroy=true` permits Terraform to empty a bucket during destroy; use with care.

## Generated names and quantity changes

Terraform creates one module instance per generated key:

- EC2: `module.ec2["standard-01"]`
- RDS: `module.rds["mysql-01"]`
- S3: `module.s3["appdata-01"]`

Increasing quantity appends numbered resources. Decreasing quantity removes the highest-numbered resources from that pool. Renaming a pool changes generated identities and can cause replacement. Always inspect the saved plan for creates, updates, replacements and destroys before applying.

A fixed quantity pool is **Terraform-managed desired quantity**, not runtime autoscaling. For EC2 fleets that must scale automatically in response to demand, use an Auto Scaling Group. RDS and S3 pools are not autoscaling services; they represent separately provisioned databases and buckets.

## Configure credentials and plan

From the project root in PowerShell, use the configured AWS CLI profile. Confirm the identity before planning:

```powershell
aws sts get-caller-identity
```

If any RDS pool has quantity > 0, set the database password in the same PowerShell session:

```powershell
.\scripts\set-db-password.ps1
```

Then preview a team's resources:

```powershell
.\scripts\plan.ps1 -Team team3 -Environment dev -Profile terraform
```

The plan script validates and saves a plan; it does not create AWS resources. Apply and destroy require explicit confirmation:

```powershell
.\scripts\apply.ps1 -Team team3 -Environment dev -Profile terraform
.\scripts\destroy.ps1 -Team team3 -Environment dev -Profile terraform
```

## Guardrails and cost

The sample validation allows up to 50 EC2 instances, 5 RDS instances, and 10 S3 buckets per team/environment across all pools. EC2 types are limited to `t3.micro`, `t3.small`, and `t3.medium`; RDS classes to `db.t3.micro` and `db.t3.small`; S3 bucket names are generated within the project's conservative key limits. These are learning-project validation limits, **not a promise of Free Tier eligibility**. Account signup date/plan, Region, credits, runtime, storage, backups, snapshots, requests, transfer, and current AWS offers affect cost. Two or more database instances can incur meaningful recurring charges. Check AWS Billing, Bills, Free Tier and Credits before applying.

The starter Team 3 configuration deliberately contains only one EC2, one MySQL RDS instance and one S3 bucket. Keep it small until you have reviewed AWS charges and service eligibility.

## State and migration warning

The project uses local state at `state/<team>/<environment>/terraform.tfstate`, suitable for one engineer's lab only. Do not commit state, saved plans, `.terraform/` or secrets. The pool conversion changes Terraform addresses for all three types. If resources were previously applied using the older named-map layout, Terraform may propose replacements. The earlier run was plan-only, but inspect local state and every plan action before applying. The archive excludes generated plans, local state and provider caches.
