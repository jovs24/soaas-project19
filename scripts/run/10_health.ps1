# Backend health check  (open this file, then Terminal > Run Active File)
Clear-Host
Set-Location (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
curl.exe -s -w "`nHTTP %{http_code}  time %{time_total}s`n" http://127.0.0.1:8091/health
