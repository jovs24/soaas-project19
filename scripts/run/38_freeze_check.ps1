# Week 18 freeze check: the submitted code is unchanged since tag week17-final  (Terminal > Run Active File)
Clear-Host
Set-Location (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
Write-Host ("Branch " + (git branch --show-current) + "  HEAD " + (git rev-parse --short HEAD) + "  week17-final = " + (git rev-parse --short week17-final~0)) -ForegroundColor Cyan
Write-Host "Code changes since week17-final (backend, database, flutter_web/lib, flutter_web/pubspec.yaml) - expected: none" -ForegroundColor Cyan
$d = git diff --stat week17-final -- backend database flutter_web/lib flutter_web/pubspec.yaml
if ($d) { $d } else { Write-Host "  (none)" -ForegroundColor Green }
Write-Host "Other files changed since week17-final:" -ForegroundColor Cyan
git diff --stat week17-final | Out-Host
git status --short | Out-Host
Write-Host "Health of the running build:" -ForegroundColor Cyan
curl.exe -s -w "`nHTTP %{http_code}`n" http://127.0.0.1:8091/health
