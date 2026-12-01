# Push main and all tags to the GitHub remote listed in scripts\git\github_remote.txt.
Set-Location (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
$url = (Get-Content (Join-Path $PSScriptRoot "github_remote.txt") -ErrorAction SilentlyContinue | Select-Object -First 1)
if (-not $url) { Write-Host "Add the repository URL to scripts\git\github_remote.txt first."; exit 1 }
if (-not (git remote)) { git remote add origin $url } else { git remote set-url origin $url }
git push -u origin main | Out-Host
git push origin --tags --force | Out-Host
git status | Out-Host
Write-Host ("Pushed commit " + (git rev-parse --short HEAD) + " to " + $url)
