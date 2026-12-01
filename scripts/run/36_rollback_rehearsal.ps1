# Source rollback rehearsal from tag week15-hardened  (open this file, then Terminal > Run Active File)
Clear-Host
Set-Location (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
$d = Join-Path $env:TEMP "soaas_week15_check"; if (Test-Path $d) { Remove-Item $d -Recurse -Force }; git archive --format=zip -o "$d.zip" week15-hardened; Expand-Archive "$d.zip" $d -Force; Get-ChildItem "$d\backend\server.py", "$d\database\schema.sql", "$d\flutter_web\lib\main.dart" | Format-Table FullName, Length -AutoSize; "Current branch: " + (git branch --show-current) + "  HEAD " + (git rev-parse --short HEAD)
