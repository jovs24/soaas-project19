# Prints the runtime versions used for testing (evidence for the reports).
$flutter = Join-Path $env:USERPROFILE "Documents\flutter\bin\flutter.bat"
Write-Host "=== SOAAS test environment  $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') ==="
Write-Host ("OS:      " + (Get-CimInstance Win32_OperatingSystem).Caption + " " + (Get-CimInstance Win32_OperatingSystem).Version)
Write-Host ("Python:  " + (python --version 2>&1))
# pymysql.__version__ is a fixed mysqlclient-compatibility value (1.4.6); the installed package version comes from importlib.metadata
Write-Host ("PyMySQL: " + (python -c "import importlib.metadata as m; print(m.version('PyMySQL'))" 2>&1))
Write-Host ("Git:     " + (git --version 2>&1))
$mysql = "C:\xampp\mysql\bin\mysql.exe"
if (Test-Path $mysql) { Write-Host ("MySQL:   " + (& $mysql --version 2>&1)) } else { Write-Host "MySQL:   not found at $mysql" }
$chrome = "C:\Program Files\Google\Chrome\Application\chrome.exe"
if (Test-Path $chrome) { Write-Host ("Chrome:  " + (Get-Item $chrome).VersionInfo.ProductVersion) }
if (Test-Path $flutter) { & $flutter --version } else { Write-Host "Flutter: not installed yet" }
