$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath (Split-Path -Parent $PSScriptRoot)
if (-not (Test-Path -LiteralPath '.env')) { throw 'No .env. Run ./scripts/install.ps1 first.' }
& docker compose config --quiet
if ($LASTEXITCODE -ne 0) { throw 'Compose configuration is invalid.' }
& docker compose ps
if ($LASTEXITCODE -ne 0) { throw 'Cannot inspect services.' }
& docker compose exec -T app sh -c 'curl --fail --silent --output /dev/null http://127.0.0.1:4000/health'
if ($LASTEXITCODE -ne 0) { throw 'Pass is not ready. Inspect docker compose logs --tail 50 app.' }
Write-Output 'Pass and PostgreSQL are ready. No secrets printed. Check INSTALL.md for browser/MFA verification.'
