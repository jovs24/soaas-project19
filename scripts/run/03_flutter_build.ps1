# Build the Flutter Web app (served by the API at http://127.0.0.1:8091)  (open this file, then Terminal > Run Active File)
Clear-Host
Set-Location (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
Set-Location flutter_web; & "$env:USERPROFILE\Documents\flutter\bin\flutter.bat" build web --release; Get-ChildItem build\web | Format-Table Name, Length -AutoSize
