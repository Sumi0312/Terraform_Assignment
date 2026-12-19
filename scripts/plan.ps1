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
$plansDir = Join-Path $repoRoot "plans"
$planFile = Join-Path $plansDir "$Team-$Environment.tfplan"

if (-not (Get-Command terraform -ErrorAction SilentlyContinue)) { throw "Terraform CLI not found. Install it and reopen PowerShell." }
if (-not (Get-Command aws -ErrorAction SilentlyContinue)) { throw "AWS CLI not found. Install AWS CLI v2 and reopen PowerShell." }
if (-not (Test-Path $configFile)) { throw "Configuration not found: $configFile. Copy the .tfvars.example file first." }
if ($Profile) { $env:AWS_PROFILE = $Profile }

$accountId = & aws sts get-caller-identity --query Account --output text
if ($LASTEXITCODE -ne 0) { throw "Could not identify the AWS account. Check AWS_PROFILE / SSO login." }
Write-Host "Planning for AWS account $accountId, team $Team, environment $Environment."
Write-Host "Confirm this is your demo account before proceeding."

New-Item -ItemType Directory -Force -Path $stateDir, $plansDir | Out-Null

$initArgs = @("-chdir=$stackDir", "init", "-input=false", "-reconfigure", "-backend-config=path=$stateFile")
& terraform @initArgs
if ($LASTEXITCODE -ne 0) { throw "terraform init failed." }

$validateArgs = @("-chdir=$stackDir", "validate")
& terraform @validateArgs
if ($LASTEXITCODE -ne 0) { throw "terraform validate failed." }

$planArgs = @("-chdir=$stackDir", "plan", "-input=false", "-var-file=$configFile", "-var=enable_provisioning=true", "-out=$planFile")
& terraform @planArgs
if ($LASTEXITCODE -ne 0) { throw "terraform plan failed." }

Write-Host "Plan saved to: $planFile"
Write-Host "No AWS resources have been created. Review the plan before running apply.ps1."
