# Stop whatever API server is listening on port 8091  (open this file, then Terminal > Run Active File)
Clear-Host
$pids = Get-NetTCPConnection -LocalPort 8091 -State Listen -ErrorAction SilentlyContinue | Select-Object -ExpandProperty OwningProcess -Unique
if (-not $pids) { Write-Host "No server is listening on port 8091."; return }
foreach ($p in $pids) {
    $proc = Get-Process -Id $p -ErrorAction SilentlyContinue
    Write-Host "Stopping PID $p ($($proc.ProcessName)) listening on 8091"
    Stop-Process -Id $p -Force
}
Start-Sleep -Seconds 1
if (Get-NetTCPConnection -LocalPort 8091 -State Listen -ErrorAction SilentlyContinue) { Write-Host "Still listening!" -ForegroundColor Red } else { Write-Host "Port 8091 is free." -ForegroundColor Green }
