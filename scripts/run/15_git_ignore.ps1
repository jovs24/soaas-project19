# Git ignore rules and staged files  (open this file, then Terminal > Run Active File)
Clear-Host
Set-Location (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
git check-ignore -v backend/.env.local backend/logs/server.log backups/x.sql; git status --short; git status
