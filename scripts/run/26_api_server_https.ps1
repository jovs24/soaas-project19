# Start the API server over HTTPS with the mkcert certificate  (open this file, then Terminal > Run Active File; Ctrl+C stops it)
Clear-Host
Set-Location (Join-Path (Split-Path -Parent (Split-Path -Parent $PSScriptRoot)) 'backend')
$env:SOAAS_TLS_CERT = Join-Path $env:USERPROFILE 'Documents\soaas-certs\localhost+1.pem'
$env:SOAAS_TLS_KEY  = Join-Path $env:USERPROFILE 'Documents\soaas-certs\localhost+1-key.pem'
Write-Host "Certificate: $env:SOAAS_TLS_CERT"
python server.py
