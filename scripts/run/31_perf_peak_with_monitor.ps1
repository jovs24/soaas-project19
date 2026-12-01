# Peak workload (5 clients, 60 s) with resource monitor  (open this file, then Terminal > Run Active File)
Clear-Host
Set-Location (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
$job = Start-Job -ScriptBlock { param($p) & "$p\scripts\resource_monitor.ps1" -Port 8091 -Seconds 60 } -ArgumentList (Get-Location).Path; python .\scripts\load_test.py --label peak --clients 5 --duration 60; Write-Host "`n--- resource monitor ---"; Receive-Job $job -Wait
