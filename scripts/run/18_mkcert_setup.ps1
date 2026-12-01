# Local HTTPS certificate with mkcert  (open this file, then Terminal > Run Active File)
Clear-Host
$certs = Join-Path $env:USERPROFILE "Documents\soaas-certs"      # outside the repository
New-Item -ItemType Directory -Force -Path $certs | Out-Null
$exe = Join-Path $certs "mkcert.exe"
if (-not (Test-Path $exe)) {
    $url = "https://github.com/FiloSottile/mkcert/releases/download/v1.4.4/mkcert-v1.4.4-windows-amd64.exe"
    Write-Host "Downloading mkcert v1.4.4 from $url"
    Invoke-WebRequest -Uri $url -OutFile $exe
}
& $exe -version
& $exe -install            # adds a local development CA trusted by this Windows user only
Set-Location $certs
& $exe localhost 127.0.0.1
Get-ChildItem $certs -Filter *.pem | Format-Table Name, Length, LastWriteTime -AutoSize
Write-Host "Certificates are in $certs (not in the Git repository)."
