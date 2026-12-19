# Sets TF_VAR_db_password for the current PowerShell process without echoing the password.
$ErrorActionPreference = "Stop"

$secure = Read-Host "Enter the shared demo RDS master password for this team/environment (16-41 characters)" -AsSecureString
$pointer = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($secure)
try {
    $plain = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($pointer)
    if ($plain.Length -lt 16 -or $plain.Length -gt 41) {
        throw "Password must be between 16 and 41 characters. Run this script again."
    }
    $env:TF_VAR_db_password = $plain
    Write-Host "TF_VAR_db_password is set for this PowerShell session. Do not paste it into a file or share this session."
}
finally {
    [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($pointer)
}
