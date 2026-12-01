# Week 17: publish the final state on the default branch (fast-forward main to the Week 17 commit)  (Terminal > Run Active File)
Clear-Host
Set-Location (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
Write-Host ("Current branch: " + (git branch --show-current) + "  HEAD " + (git rev-parse --short HEAD)) -ForegroundColor Cyan
git merge-base --is-ancestor origin/main HEAD
if ($LASTEXITCODE -ne 0) { Write-Host "origin/main is not an ancestor of HEAD - not a fast-forward, stopping." -ForegroundColor Red; exit 1 }
cmd /c "git push origin HEAD:main 2>&1" | Out-Host
git branch -f main HEAD | Out-Null
git fetch origin 2>$null
Write-Host "Branches after publishing:" -ForegroundColor Cyan
git branch -vv | Out-Host
git log --oneline --decorate -6 | Out-Host
git status --short | Out-Host
