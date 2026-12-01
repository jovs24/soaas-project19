# Week 15: start the testing/hardening branch from the pushed Week 14 commit  (Terminal > Run Active File)
Clear-Host
Set-Location (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
if ((git branch --show-current) -ne 'week15-testing-hardening') { cmd /c "git switch -c week15-testing-hardening 2>&1" | Out-Host }
Write-Host ("Current branch: " + (git branch --show-current)) -ForegroundColor Cyan
Write-Host "Recent commits:" -ForegroundColor Cyan
git log --oneline --decorate -3 | Out-Host
Write-Host "Tags:" -ForegroundColor Cyan
git tag | Out-Host
Write-Host "Working tree (git status --short):" -ForegroundColor Cyan
git status --short | Out-Host
