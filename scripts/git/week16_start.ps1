# Week 16: verify the Week 15 baseline and recovery tag, then start the Week 16-18 branch  (Terminal > Run Active File)
Clear-Host
Set-Location (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
Write-Host "Baseline before Week 16:" -ForegroundColor Cyan
Write-Host ("  branch " + (git branch --show-current) + "   HEAD " + (git rev-parse --short HEAD))
git log --oneline --decorate -3 | Out-Host
Write-Host "Recovery tag week15-hardened (local and on GitHub):" -ForegroundColor Cyan
git tag -n1 week15-hardened | Out-Host
cmd /c "git ls-remote --tags origin week15-hardened 2>&1" | Out-Host
if ((git branch --show-current) -ne 'week16-18-development') { cmd /c "git switch -c week16-18-development 2>&1" | Out-Host }
Write-Host ("Now on branch: " + (git branch --show-current)) -ForegroundColor Cyan
Write-Host "Working tree (git status --short):" -ForegroundColor Cyan
git status --short | Out-Host
