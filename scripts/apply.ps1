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
$stateDir = Join-Path $repoRoot "state\$Team\$Environment"
$stateFile = Join-Path $stateDir "terraform.tfstate"
$planFile = Join-Path $repoRoot "plans\$Team-$Environment.tfplan"

if (-not (Get-Command terraform -ErrorAction SilentlyContinue)) { throw "Terraform CLI not found." }
if (-not (Get-Command aws -ErrorAction SilentlyContinue)) { throw "AWS CLI not found." }
if (-not (Test-Path $planFile)) { throw "Saved plan not found. Run scripts/plan.ps1 first." }
if ($Profile) { $env:AWS_PROFILE = $Profile }

$accountId = & aws sts get-caller-identity --query Account --output text
if ($LASTEXITCODE -ne 0) { throw "Could not identify the AWS account. Check AWS_PROFILE / SSO login." }
Write-Host "Target AWS account: $accountId"
$confirmation = Read-Host "This creates real AWS resources and may consume credits or incur charges. Type APPLY $Team $Environment to continue"
if ($confirmation -cne "APPLY $Team $Environment") { throw "Apply cancelled." }

New-Item -ItemType Directory -Force -Path $stateDir | Out-Null
$initArgs = @("-chdir=$stackDir", "init", "-input=false", "-reconfigure", "-backend-config=path=$stateFile")
& terraform @initArgs
if ($LASTEXITCODE -ne 0) { throw "terraform init failed." }

$applyArgs = @("-chdir=$stackDir", "apply", "-input=false", $planFile)
& terraform @applyArgs
if ($LASTEXITCODE -ne 0) { throw "terraform apply failed. Review the error and state before retrying." }

Remove-Item -LiteralPath $planFile -Force -ErrorAction SilentlyContinue
Write-Host "Apply completed. The saved plan file was removed. Run destroy.ps1 after the exercise."
