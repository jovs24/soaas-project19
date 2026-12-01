# Start the API server over plain HTTP (development default)  (open this file, then Terminal > Run Active File; Ctrl+C stops it)
Clear-Host
Set-Location (Join-Path (Split-Path -Parent (Split-Path -Parent $PSScriptRoot)) 'backend')
Remove-Item Env:SOAAS_TLS_CERT, Env:SOAAS_TLS_KEY -ErrorAction SilentlyContinue
python server.py
