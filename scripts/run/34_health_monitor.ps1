# Health monitoring (10 samples, 2 s)  (open this file, then Terminal > Run Active File)
Clear-Host
Set-Location (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
python .\scripts\health_monitor.py --samples 10 --interval 2
