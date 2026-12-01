# OpenAPI spec vs implemented routes  (open this file, then Terminal > Run Active File)
Clear-Host
Set-Location (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
python .\scripts\checks\openapi_check.py
