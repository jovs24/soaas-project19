# Push the current branch and all tags to the GitHub remote listed in scripts\git\github_remote.txt.
Set-Location (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
$url = (Get-Content (Join-Path $PSScriptRoot "github_remote.txt") -ErrorAction SilentlyContinue | Select-Object -First 1)
if (-not $url) { Write-Host "Add the repository URL to scripts\git\github_remote.txt first."; exit 1 }
if (-not (git remote)) { git remote add origin $url } else { git remote set-url origin $url }
$branch = git branch --show-current
cmd /c "git push -u origin $branch 2>&1" | Out-Host
cmd /c "git push origin --tags --force 2>&1" | Out-Host
git status | Out-Host
Write-Host ("Pushed " + $branch + " at commit " + (git rev-parse --short HEAD) + " to " + $url)
