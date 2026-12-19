[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [ValidatePattern('^[a-z0-9][a-z0-9-]*$')]
    [string]$Team,

    [ValidatePattern('^[a-z0-9][a-z0-9-]*$')]
    [string]$Environment = "dev",

    [string]$Profile = ""
)

$ErrorActionPreference = "Stop"
$repoRoot = Split-Path -Parent $PSScriptRoot
$stackDir = Join-Path $repoRoot "stacks\aws-infrastructure"
$configFile = Join-Path $repoRoot "configurations\teams\$Team\$Environment.tfvars"
$stateDir = Join-Path $repoRoot "state\$Team\$Environment"
$stateFile = Join-Path $stateDir "terraform.tfstate"

if (-not (Get-Command terraform -ErrorAction SilentlyContinue)) { throw "Terraform CLI not found." }
if (-not (Get-Command aws -ErrorAction SilentlyContinue)) { throw "AWS CLI not found." }
if (-not (Test-Path $configFile)) { throw "Configuration not found: $configFile" }
if (-not (Test-Path $stateFile)) { throw "State file not found: $stateFile. Nothing to destroy from this local state." }
if ($Profile) { $env:AWS_PROFILE = $Profile }

$accountId = & aws sts get-caller-identity --query Account --output text
if ($LASTEXITCODE -ne 0) { throw "Could not identify the AWS account. Check AWS_PROFILE / SSO login." }
Write-Host "Target AWS account: $accountId"
$confirmation = Read-Host "This permanently destroys the resources tracked for $Team/$Environment. Type DESTROY $Team $Environment to continue"
if ($confirmation -cne "DESTROY $Team $Environment") { throw "Destroy cancelled." }

$initArgs = @("-chdir=$stackDir", "init", "-input=false", "-reconfigure", "-backend-config=path=$stateFile")
& terraform @initArgs
if ($LASTEXITCODE -ne 0) { throw "terraform init failed." }

$destroyArgs = @("-chdir=$stackDir", "destroy", "-input=false", "-auto-approve", "-var-file=$configFile", "-var=enable_provisioning=true")
& terraform @destroyArgs
if ($LASTEXITCODE -ne 0) { throw "terraform destroy failed. Review the error and AWS Console before retrying." }

Write-Host "Destroy completed for $Team/$Environment. Verify the AWS Console and Billing pages."
