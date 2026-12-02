$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath (Split-Path -Parent $PSScriptRoot)
if (-not (Test-Path -LiteralPath '.env')) { throw 'No installation configuration.' }
$passStamp = [DateTime]::UtcNow.ToString('yyyyMMddTHHmmssZ') + '-' + [Guid]::NewGuid().ToString('N').Substring(0,8)
$passDirectory = Join-Path 'backups' $passStamp
New-Item -ItemType Directory -Path $passDirectory | Out-Null
$passTemporary = "/tmp/pass-backup-$passStamp.dump"
try {
    & docker compose exec -T db pg_dump -U pass -d pass_prod -Fc -f $passTemporary
    if ($LASTEXITCODE -ne 0) { throw 'Database backup failed.' }
    # Docker copy preserves binary dumps on Windows PowerShell 5.1 too.
    & docker compose cp "db:$passTemporary" (Join-Path $passDirectory 'database.dump')
    if ($LASTEXITCODE -ne 0) { throw 'Database backup copy failed.' }
} finally { & docker compose exec -T db rm -f $passTemporary }
Write-Output "Database backup saved to $passDirectory/database.dump (includes encrypted documents)."
Write-Output 'Back up .env separately to secure storage. Read INSTALL.md before restoring.'
