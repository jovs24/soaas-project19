# Passwords and tokens stored only as hashes  (open this file, then Terminal > Run Active File)
Clear-Host
Set-Location (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
python .\scripts\checks\show_hashes.py
