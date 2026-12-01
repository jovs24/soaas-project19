# Week 16 — Recovery, Rollback and Readiness Plan

## Rollback triggers
- `/health` returns 503 (database down) or no response for more than 2 consecutive checks
- Regression suite (`test_api.py`) fails after a change
- Data corruption or accidental deletion in `soaas_db`

## 1. Service recovery (backend down)
1. Ctrl+C the server (or close the window) — this is the failure injection.
2. `curl.exe -s -o NUL -w "%{http_code}" http://127.0.0.1:8091/health` → `000`.
3. In Flutter press **Refresh** → status shows "Could not reach the API: ClientException…"; the app stays open.
4. Restart `python server.py` → `/health` 200.
5. Press **Refresh** (or log in again if the session expired) → "Data loaded (authorized session)".

## 2. Database recovery (MySQL down)
1. Stop MySQL in XAMPP → `/health` returns **503** with `"database": "down"`; the API keeps running.
2. Start MySQL again → `/health` 200, `"database": "up"`.

## 3. Source rollback rehearsal
```powershell
git tag week15-hardened            # if not yet tagged
git archive --format=zip -o $env:TEMP\soaas_week15.zip week15-hardened
Expand-Archive $env:TEMP\soaas_week15.zip $env:TEMP\soaas_week15
dir $env:TEMP\soaas_week15\backend\server.py, $env:TEMP\soaas_week15\flutter_web\lib\main.dart
```
The working branch is not changed.

## 4. Database backup and restore rehearsal
```powershell
powershell -ExecutionPolicy Bypass -File scripts\backup_db.ps1 -RestoreTo soaas_restore_check
```
Creates `backups/soaas_<timestamp>.sql` (ignored by Git), restores it into a **separate** database, and prints row counts to compare with `soaas_db`. Drop `soaas_restore_check` afterwards.

## Readiness decision
**Not ready for public production.** Suitable for continued local educational testing. Before deployment: hosted HTTPS with a real certificate, a production MySQL account (not root), rate limiting and lockout, scheduled backups, a real notification provider, and monitoring with alerts.
