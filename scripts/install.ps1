param([switch]$ConfigureOnly, [switch]$Https, [switch]$Help)
$ErrorActionPreference = 'Stop'
if ($Help) { Write-Output 'Usage: ./scripts/install.ps1 [-ConfigureOnly | -Https]'; exit 0 }
if ($ConfigureOnly -and $Https) { throw 'Choose only ConfigureOnly or Https.' }
$passRoot = Split-Path -Parent $PSScriptRoot
Set-Location -LiteralPath $passRoot
function Invoke-PassDocker { & docker @args; if ($LASTEXITCODE -ne 0) { throw 'Docker command failed. Configuration and data were preserved.' } }
if (-not (Get-Command docker -ErrorAction SilentlyContinue)) { throw 'Install Docker Desktop/Engine with Compose first.' }
Invoke-PassDocker compose version
& docker info *> $null
if ($LASTEXITCODE -ne 0) { throw 'Start Docker Desktop/Engine and try again.' }
$passEnvPath = Join-Path $passRoot '.env'
if (-not (Test-Path -LiteralPath $passEnvPath)) {
    function New-PassBytes([int]$Size) {
        $bytes = New-Object byte[] $Size
        $generator = [Security.Cryptography.RandomNumberGenerator]::Create()
        try { $generator.GetBytes($bytes) } finally { $generator.Dispose() }
        return ,$bytes
    }
    $passDb = [BitConverter]::ToString((New-PassBytes 32)).Replace('-', '').ToLowerInvariant()
    $passSecret = [Convert]::ToBase64String((New-PassBytes 64))
    $passKey = [Convert]::ToBase64String((New-PassBytes 32))
    $passProject = [BitConverter]::ToString((New-PassBytes 4)).Replace('-', '').ToLowerInvariant()
    $passConfig = @"
COMPOSE_PROJECT_NAME=pass-$passProject
PASS_DB_PASSWORD=$passDb
SECRET_KEY_BASE=$passSecret
PASS_CLOAK_KEY=$passKey
PASS_PUBLIC_URL=http://localhost:4000
PHX_HOST=localhost
PASS_HTTP_PORT=4000
PASS_MAILBOX_PORT=8025
PASS_MAILER=mailpit
PASS_MAIL_FROM=pass@localhost.test
RESEND_API_KEY=
"@
    # CreateNew refuses to replace keys even if a second installer races this one.
    $passStream = [IO.File]::Open($passEnvPath, [IO.FileMode]::CreateNew, [IO.FileAccess]::Write, [IO.FileShare]::None)
    try {
        if ($env:OS -eq 'Windows_NT') {
            $passAcl = New-Object Security.AccessControl.FileSecurity
            $passAcl.SetAccessRuleProtection($true, $false)
            $passIdentity = [Security.Principal.WindowsIdentity]::GetCurrent().User
            $passAcl.AddAccessRule((New-Object Security.AccessControl.FileSystemAccessRule($passIdentity, 'FullControl', 'Allow')))
            Set-Acl -LiteralPath $passEnvPath -AclObject $passAcl
        }
        $passBytes = [Text.Encoding]::UTF8.GetBytes($passConfig.Replace("`r`n", "`n") + "`n")
        $passStream.Write($passBytes, 0, $passBytes.Length)
    } finally { $passStream.Dispose() }
    $passConfig = $null; $passKey = $null; $passSecret = $null; $passDb = $null
    Write-Output 'Created private .env. Back it up separately; it contains the only vault encryption key.'
} else { Write-Output 'Keeping existing .env and encryption keys.' }
Invoke-PassDocker compose config --quiet
if ($ConfigureOnly) { exit 0 }
if ($Https) {
    Invoke-PassDocker compose build app
    Invoke-PassDocker compose up -d --wait db
    Invoke-PassDocker compose run --rm --no-deps app check-owner
    Invoke-PassDocker compose --profile https up -d --build --wait --wait-timeout 180
    Write-Output 'HTTPS services started. Verify certificate, email, passkeys and backups using INSTALL.md.'
} else {
    Invoke-PassDocker compose up -d --build --wait --wait-timeout 180
    Write-Output 'Pass is ready. Open PASS_PUBLIC_URL from .env (default http://localhost:4000).'
    Write-Output 'Local confirmation/login emails: http://localhost:8025 (or PASS_MAILBOX_PORT).'
    Write-Output 'The owner must register and confirm their own account. See INSTALL.md.'
}
