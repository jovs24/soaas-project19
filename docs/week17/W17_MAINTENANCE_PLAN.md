# Week 17 — Maintenance Plan

| Task | Frequency | How |
|---|---|---|
| Database backup | Weekly and before every schema change | `scripts/backup_db.ps1` or `scripts/run/35_backup_restore.ps1` |
| Restore rehearsal | Monthly | `scripts/run/35_backup_restore.ps1` (restores into `soaas_restore_check`, compares row counts, drops it) |
| Regression tests | Before every commit/merge | `scripts/run/20_api_tests.ps1` (31 tests), `23_flutter_test.ps1`, `24_flutter_analyze.ps1` |
| Security smoke | After auth or route changes | `python test_security.py` |
| Release expired reservations | Daily (manual button or scheduled task calling `/automation/release-expired`) | Admin dashboard |
| Review `manual_review` events | Daily | Event log page |
| Dependency updates | Each semester | `pip list --outdated`, `flutter pub outdated`; rerun `flutter analyze` (a framework deprecation was found and fixed in Week 17) |
| Log review | Weekly | `backend/logs/server.log` (contains paths only) |
| API documentation check | After any route change | `scripts/run/37_openapi_check.ps1` (spec vs code) |
| Account review | Each semester | Deactivate graduated students (`users.is_active = 0`) |

## Adding a new feature
1. Branch from `main`. 2. Update `schema.sql` if needed and write a migration note. 3. Add the route in `server.py` and a test in `test_api.py`. 4. Update `W17_OPENAPI.yaml` and README. 5. Run all tests, then merge.

## Known limitations / backlog
Scheduled (cron) automation instead of manual trigger · real email notifications · password reset · audit export (CSV/PDF) · pagination for large activity lists · deployment with production HTTPS.
