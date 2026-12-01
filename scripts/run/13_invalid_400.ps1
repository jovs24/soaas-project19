# Invalid input (expect 400)  (open this file, then Terminal > Run Active File)
Clear-Host
Set-Location (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
& .\scripts\checks\invalid_input_400.ps1
