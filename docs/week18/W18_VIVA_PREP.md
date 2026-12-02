# Week 18 — Viva Preparation (practice questions)

Answer each in your own words; open the named file to check.

1. **What are the three statuses and who changes them?** available → reserved (student reserves or admin assigns) → approved (admin). Reject, cancel or expiry return to available; revoke returns approved to reserved. `backend/server.py`, `database/schema.sql` (ENUM).
2. **How is double booking prevented?** The reserve UPDATE only succeeds `WHERE status = 'available'`; a second student gets 409. Test T15; venue/time overlap is T28.
3. **Where is the assigned student stored?** `activities.assigned_student_id`, a foreign key to `users`.
4. **How are passwords stored?** scrypt hashes (`scrypt$16384$8$1$…`), never plain text. W14_E11.
5. **How does a login session work?** A random bearer token is returned once; only its SHA-256 hash is stored in `sessions`, with a 15-minute expiry and revocation on logout. W14_E09, T24, T25.
6. **Why does a student get 403 on /approve even with a valid token?** Roles are checked on the server for every admin route; hiding buttons is not security. W14_E06, T05.
7. **What happens if MySQL stops?** `/health` returns 503 `database: down`; it recovers to 200 after MySQL restarts. W16_E15.
8. **What did the load test show?** Peak 5 clients: 300/300 successful, mean 37.1 ms, p95 40.5 ms; about 17 MB memory. W16_E06–E08.
9. **What defect did you fix in Week 17?** `flutter analyze` flagged the deprecated material import; switched to `material_ui`, analyze clean, tests pass. W17_11.
10. **What is simulated, and why say so?** Reminders are recorded in the event log, not sent. Saying so avoids claiming a feature that does not exist.
11. **How do you know the API documentation is correct?** `scripts/run/37_openapi_check.ps1` compares the routes in server.py with W17_OPENAPI.yaml: 20/20.
12. **How would you recover from a bad release?** Check out tag `week15-hardened` (or later tag) and restore the MySQL dump with `35_backup_restore.ps1`. W16_E16.
13. **What would you change for production?** Production server framework, CA HTTPS, least-privilege DB account, scheduler, real notifications, independent UAT. W18_UNRESOLVED_ISSUES.md.
14. **What was AI assistance used for?** Claude wrote code, scripts and reports and operated tests at my direction; I must be able to explain every part above.
