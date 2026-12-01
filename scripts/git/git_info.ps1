# Shows Git identity, remote and recent history. Run with Terminal > Run Active File.
Set-Location (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
'user.name  = ' + (git config user.name)
'user.email = ' + (git config user.email)
'helper     = ' + (git config credential.helper)
if (Test-Path .git) { git remote -v; git log --oneline -5; git tag } else { 'No repository yet' }
