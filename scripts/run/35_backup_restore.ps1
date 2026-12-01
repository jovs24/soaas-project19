# Database backup and restore rehearsal  (open this file, then Terminal > Run Active File)
Clear-Host
Set-Location (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
python .\scripts\setup\backup_restore.py
