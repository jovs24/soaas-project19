# Week 16 - sample CPU and memory of the process that owns the API port.
# Run in a second PowerShell window WHILE a load test is running:
#   powershell -ExecutionPolicy Bypass -File scripts\resource_monitor.ps1 -Port 8091 -Seconds 60
param(
    [int]$Port = 8091,
    [int]$Seconds = 60,
    [double]$IntervalSeconds = 0.5
)

$conn = Get-NetTCPConnection -LocalPort $Port -State Listen -ErrorAction SilentlyContinue | Select-Object -First 1
if (-not $conn) { Write-Host "No process is listening on port $Port. Start the backend first."; exit 1 }
$procId = $conn.OwningProcess
$proc = Get-Process -Id $procId
$cores = [Environment]::ProcessorCount
Write-Host "Monitoring PID $procId ($($proc.ProcessName)) on port $Port; logical processors: $cores"

$samples = @()
$prevCpu = $proc.CPU
$prevTime = Get-Date
$end = (Get-Date).AddSeconds($Seconds)
while ((Get-Date) -lt $end) {
    Start-Sleep -Milliseconds ([int]($IntervalSeconds * 1000))
    $proc.Refresh()
    $now = Get-Date
    $cpuDelta = $proc.CPU - $prevCpu
    $elapsed = ($now - $prevTime).TotalSeconds
    $cpuPct = if ($elapsed -gt 0) { [math]::Round(($cpuDelta / $elapsed / $cores) * 100, 2) } else { 0 }
    $memMb = [math]::Round($proc.WorkingSet64 / 1MB, 2)
    $samples += [pscustomobject]@{ Time = $now.ToString("HH:mm:ss.fff"); CpuPct = $cpuPct; WorkingSetMB = $memMb }
    $prevCpu = $proc.CPU
    $prevTime = $now
}

$outDir = Join-Path $PSScriptRoot "..\docs\week16"
New-Item -ItemType Directory -Force -Path $outDir | Out-Null
$csv = Join-Path $outDir "resource_samples.csv"
$samples | Export-Csv -NoTypeInformation -Path $csv

$cpu = $samples | Measure-Object -Property CpuPct -Average -Maximum
$mem = $samples | Measure-Object -Property WorkingSetMB -Average -Maximum
Write-Host ""
Write-Host "Samples:              $($samples.Count)"
Write-Host ("Average / peak CPU:   {0:N2}% / {1:N2}%  (low values are limited by sampling resolution)" -f $cpu.Average, $cpu.Maximum)
Write-Host ("Average / peak memory: {0:N2} MB / {1:N2} MB" -f $mem.Average, $mem.Maximum)
Write-Host "Saved: $csv"
