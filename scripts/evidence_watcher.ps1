# Evidence screenshot helper.
# Watches evidence\requests\ for *.req files. Each file is named <EvidenceName>.req and contains
#   line 1: part of the window title to bring to the front (optional)
#   line 2: optional crop as fractions of the screen: left,top,width,height (e.g. 0.3,0.05,0.7,0.95)
# It then captures the primary screen to evidence\<EvidenceName>.png and writes <EvidenceName>.done.
# Stop with Ctrl+C or by closing the task terminal.
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class Win {
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int n);
  [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr h);
  [DllImport("user32.dll")] public static extern void keybd_event(byte k, byte s, uint f, UIntPtr e);
  [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
}
"@
[Win]::SetProcessDPIAware() | Out-Null

$root = Split-Path -Parent $PSScriptRoot
$evidence = Join-Path $root "evidence"
$requests = Join-Path $evidence "requests"
New-Item -ItemType Directory -Force -Path $requests | Out-Null
Write-Host "Evidence watcher running. Screenshots go to $evidence"

function Focus-Window([string]$title) {
    if (-not $title) { return }
    $p = Get-Process | Where-Object { $_.MainWindowHandle -ne 0 -and $_.MainWindowTitle -like "*$title*" } | Select-Object -First 1
    if (-not $p) { Write-Host "  window '$title' not found; capturing as-is"; return }
    $h = $p.MainWindowHandle
    if ([Win]::IsIconic($h)) { [Win]::ShowWindow($h, 9) | Out-Null }
    [Win]::keybd_event(0x12, 0, 0, [UIntPtr]::Zero)      # Alt down: lets a background process take focus
    [Win]::SetForegroundWindow($h) | Out-Null
    [Win]::keybd_event(0x12, 0, 2, [UIntPtr]::Zero)      # Alt up
    Start-Sleep -Milliseconds 400
    if ([Win]::GetForegroundWindow() -ne $h) {             # still behind another window:
        [Win]::ShowWindow($h, 6) | Out-Null                # minimize, then restore, to raise it
        Start-Sleep -Milliseconds 400
        [Win]::ShowWindow($h, 9) | Out-Null
        [Win]::SetForegroundWindow($h) | Out-Null
    }
    if ([Win]::GetForegroundWindow() -ne $h) { Write-Host "  could not bring '$title' to the front" }
}

while ($true) {
    Get-ChildItem -Path $requests -Filter *.req -ErrorAction SilentlyContinue | ForEach-Object {
        $name = $_.BaseName
        $lines = @(Get-Content $_.FullName -ErrorAction SilentlyContinue)
        Remove-Item $_.FullName -Force
        Focus-Window ($lines | Select-Object -First 1)
        Start-Sleep -Milliseconds 1500
        $b = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
        $x = $b.X; $y = $b.Y; $w = $b.Width; $h = $b.Height
        if ($lines.Count -ge 2 -and $lines[1] -match '^[\d.]+,[\d.]+,[\d.]+,[\d.]+$') {
            $f = $lines[1].Split(',') | ForEach-Object { [double]$_ }
            $x = [int]($b.X + $f[0] * $b.Width); $y = [int]($b.Y + $f[1] * $b.Height)
            $w = [int]($f[2] * $b.Width); $h = [int]($f[3] * $b.Height)
        }
        $bmp = New-Object System.Drawing.Bitmap $w, $h
        $g = [System.Drawing.Graphics]::FromImage($bmp)
        $g.CopyFromScreen($x, $y, 0, 0, $bmp.Size)
        $out = Join-Path $evidence "$name.png"
        $bmp.Save($out, [System.Drawing.Imaging.ImageFormat]::Png)
        $g.Dispose(); $bmp.Dispose()
        Set-Content -Path (Join-Path $requests "$name.done") -Value (Get-Date -Format o)
        Write-Host "$(Get-Date -Format HH:mm:ss) saved $name.png"
    }
    Start-Sleep -Milliseconds 400
}
