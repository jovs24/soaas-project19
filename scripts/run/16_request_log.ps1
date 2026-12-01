# Request log shows path only  (open this file, then Terminal > Run Active File)
Clear-Host
Set-Location (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
Get-Content .\backend\logs\server.log -Tail 20
