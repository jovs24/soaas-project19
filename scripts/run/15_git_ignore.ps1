# Git ignore rules: secrets, logs and backups never reach the repository  (open this file, then Terminal > Run Active File)
Clear-Host
Set-Location (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
Write-Host "git check-ignore -v (which .gitignore rule hides each sensitive path):" -ForegroundColor Cyan
git check-ignore -v backend/.env.local backend/logs/server.log backups/soaas_backup.sql localhost+1-key.pem flutter_web/build/web/index.html
Write-Host ""
Write-Host "Sensitive paths visible to git (tracked, staged or untracked) - expected: none (.env.example is a template with no secrets)" -ForegroundColor Cyan
$hits = git ls-files --cached --others --exclude-standard | Select-String -Pattern '\.env(\.local)?$|\.pem$|^backups/|\.log$|server\.log'
if ($hits) { $hits } else { Write-Host "  (none)" -ForegroundColor Green }
Write-Host ""
Write-Host "Tracked files in the repository: $((git ls-files | Measure-Object).Count)"
