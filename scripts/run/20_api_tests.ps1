# API regression suite (31 tests)  (open this file, then Terminal > Run Active File)
Clear-Host
Set-Location (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
Set-Location backend; python -m unittest -v test_api.py
