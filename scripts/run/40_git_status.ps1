# Git status and history  (open this file, then Terminal > Run Active File)
Clear-Host
Set-Location (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
git branch --show-current; git log --oneline --decorate -8; git status
