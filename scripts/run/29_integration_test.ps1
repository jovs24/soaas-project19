# Flutter Web browser integration test in Chrome (3 tests, incl. a real student login)  (Terminal > Run Active File)
# Needs the API running (task 10). Downloads the ChromeDriver that matches the installed Chrome on first use.
Clear-Host
$root = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$chrome = @("$env:ProgramFiles\Google\Chrome\Application\chrome.exe", "${env:ProgramFiles(x86)}\Google\Chrome\Application\chrome.exe", "$env:LOCALAPPDATA\Google\Chrome\Application\chrome.exe") | Where-Object { Test-Path $_ } | Select-Object -First 1
$ver = (Get-Item $chrome).VersionInfo.ProductVersion
$major = $ver.Split('.')[0]
Write-Host "Chrome $ver"
$dir = Join-Path $env:USERPROFILE "Documents\chromedriver"
$exe = Join-Path $dir "chromedriver-win64\chromedriver.exe"
if (-not (Test-Path $exe)) {
    $drv = (Invoke-WebRequest -UseBasicParsing "https://googlechromelabs.github.io/chrome-for-testing/LATEST_RELEASE_$major").Content.Trim()
    Write-Host "Downloading ChromeDriver $drv ..."
    New-Item -ItemType Directory -Force $dir | Out-Null
    $zip = Join-Path $dir "chromedriver.zip"
    Invoke-WebRequest -UseBasicParsing "https://storage.googleapis.com/chrome-for-testing-public/$drv/win64/chromedriver-win64.zip" -OutFile $zip
    Expand-Archive $zip $dir -Force
}
& $exe --version
Get-Process chromedriver -ErrorAction SilentlyContinue | Stop-Process -Force
$cd = Start-Process $exe -ArgumentList "--port=4444" -PassThru -WindowStyle Hidden
Start-Sleep -Seconds 2
# Student password comes from the untracked backend\.env.local and is never printed.
$line = Get-Content (Join-Path $root "backend\.env.local") | Where-Object { $_ -like "SOAAS_STUDENT_PASSWORD=*" } | Select-Object -First 1
$pw = $line.Substring($line.IndexOf('=') + 1)
Set-Location (Join-Path $root "flutter_web")
& "$env:USERPROFILE\Documents\flutter\bin\flutter.bat" drive --driver=test_driver/integration_test.dart --target=integration_test/app_test.dart -d web-server --browser-name=chrome --driver-port=4444 --no-headless "--dart-define=SOAAS_IT_STUDENT_PASSWORD=$pw"
$code = $LASTEXITCODE
Stop-Process -Id $cd.Id -Force -ErrorAction SilentlyContinue
Write-Host ""
Write-Host ("flutter drive exit code: " + $code)
