# Protected route without token (expect 401)  (open this file, then Terminal > Run Active File)
Clear-Host
Set-Location (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
curl.exe -s -w "`nHTTP %{http_code}`n" http://127.0.0.1:8091/summary
