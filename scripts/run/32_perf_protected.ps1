# Protected /summary workload (60 s)  (open this file, then Terminal > Run Active File)
Clear-Host
Set-Location (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
python .\scripts\load_test.py --label protected --endpoint /summary --login STU-0001 --duration 60
