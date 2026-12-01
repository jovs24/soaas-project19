# Security smoke test over HTTPS  (open this file, then Terminal > Run Active File)
Clear-Host
Set-Location (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
Set-Location backend; python test_security.py https://localhost:8091
