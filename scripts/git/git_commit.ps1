# Commit everything that is not ignored and tag it. Creates the repository on first use.
param([string]$Message, [string]$Tag)
Set-Location (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
if (-not (Test-Path .git)) {
    git init -b main | Out-Host
    if (-not (git config user.name))  { git config user.name "Joven D. Margen" }
    if (-not (git config user.email)) { git config user.email "jovenmargen@users.noreply.github.com" }
}
git add -A
$trailer = "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`nClaude-Session: https://claude.ai/code/session_01Cj9zkhZE74wYES6bxA56nX"
git commit -m $Message -m $trailer | Out-Host
if ($Tag) { git tag -f -a $Tag -m $Message | Out-Null; Write-Host "Tagged $Tag" }
Write-Host ""
Write-Host ("Branch: " + (git branch --show-current) + "   Commit: " + (git rev-parse --short HEAD))
git log --oneline -3 | Out-Host
git status --short | Out-Host
