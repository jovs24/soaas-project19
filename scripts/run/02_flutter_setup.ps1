# Create Flutter web scaffold and get packages  (open this file, then Terminal > Run Active File)
Clear-Host
Set-Location (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
Set-Location flutter_web; & "$env:USERPROFILE\Documents\flutter\bin\flutter.bat" config --enable-web; & "$env:USERPROFILE\Documents\flutter\bin\flutter.bat" create . --platforms=web --project-name soaas_web; & "$env:USERPROFILE\Documents\flutter\bin\flutter.bat" pub get
