# Student calls admin-only approve (expect 403)  (open this file, then Terminal > Run Active File)
Clear-Host
Set-Location (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
& .\scripts\checks\student_approve_403.ps1
