# Ordinary workload (1 client, 60 s)  (open this file, then Terminal > Run Active File)
Clear-Host
Set-Location (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
python .\scripts\load_test.py --label ordinary --clients 1 --duration 60
