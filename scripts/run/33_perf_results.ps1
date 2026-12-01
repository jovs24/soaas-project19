# Results table  (open this file, then Terminal > Run Active File)
Clear-Host
Set-Location (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
Import-Csv .\docs\week16\results.csv | Format-Table label, requests, successful, failed, error_pct, mean_ms, p50_ms, p95_ms, throughput_rps -AutoSize
