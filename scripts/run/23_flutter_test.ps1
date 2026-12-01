# Flutter widget tests  (open this file, then Terminal > Run Active File)
Clear-Host
Set-Location (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
Set-Location flutter_web; & "$env:USERPROFILE\Documents\flutter\bin\flutter.bat" test
