# Repository state: local vs GitHub, working tree and ignore rules. Run with Terminal > Run Active File.
Clear-Host
Set-Location (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
Write-Host "Local branches (tracking and ahead/behind):" -ForegroundColor Cyan
git branch -vv | Out-Host
Write-Host "Branches and tags on GitHub (git ls-remote origin):" -ForegroundColor Cyan
cmd /c "git ls-remote --heads --tags origin 2>&1" | Out-Host
Write-Host "Working tree (git status):" -ForegroundColor Cyan
git status | Out-Host
Write-Host "Ignored sensitive paths:" -ForegroundColor Cyan
git check-ignore -v backend/.env.local backend/logs/server.log | Out-Host
