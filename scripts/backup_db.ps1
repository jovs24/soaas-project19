# Week 16 - MySQL backup and restore rehearsal (XAMPP default paths).
#   Backup :  powershell -ExecutionPolicy Bypass -File scripts\backup_db.ps1
#   Restore rehearsal into a separate database (never overwrites soaas_db):
#             powershell -ExecutionPolicy Bypass -File scripts\backup_db.ps1 -RestoreTo soaas_restore_check
param(
    [string]$Database = "soaas_db",
    [string]$User = "root",
    [string]$MysqlBin = "C:\xampp\mysql\bin",
    [string]$RestoreTo = ""
)

$backupDir = Join-Path $PSScriptRoot "..\backups"     # ignored by Git
New-Item -ItemType Directory -Force -Path $backupDir | Out-Null
$stamp = Get-Date -Format "yyyyMMdd_HHmmss"
$file = Join-Path $backupDir "soaas_$stamp.sql"

Write-Host "Backing up $Database to $file"
& "$MysqlBin\mysqldump.exe" -u $User -p --single-transaction --routines $Database --result-file="$file"
if ($LASTEXITCODE -ne 0) { Write-Host "Backup failed."; exit 1 }
Write-Host ("Backup size: {0:N1} KB" -f ((Get-Item $file).Length / 1KB))

if ($RestoreTo) {
    if ($RestoreTo -eq $Database) { Write-Host "Refusing to restore over the live database."; exit 1 }
    Write-Host "Restoring into $RestoreTo for verification..."
    & "$MysqlBin\mysql.exe" -u $User -p -e "DROP DATABASE IF EXISTS $RestoreTo; CREATE DATABASE $RestoreTo CHARACTER SET utf8mb4;"
    $sqlPath = (Resolve-Path $file).Path -replace '\\', '/'
    & "$MysqlBin\mysql.exe" -u $User -p $RestoreTo -e "source $sqlPath"
    & "$MysqlBin\mysql.exe" -u $User -p -e "SELECT 'activities' AS tbl, COUNT(*) AS rows_ FROM $RestoreTo.activities UNION ALL SELECT 'users', COUNT(*) FROM $RestoreTo.users UNION ALL SELECT 'events', COUNT(*) FROM $RestoreTo.events;"
    Write-Host "Compare these counts with soaas_db to confirm the restore."
}
