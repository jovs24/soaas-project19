# Week 17 — Planned vs Implemented Architecture

| Area | Planned | Implemented | Note |
|---|---|---|---|
| Frontend | Flutter Web | Flutter Web with the `material_ui` package (Material 3), single dashboard with role-based controls | Built with `flutter build web` and served by the API on the same origin |
| Backend | REST API | Python standard-library HTTP server, JSON routes | No framework; easy to read, not built for high load |
| Database | MySQL | MySQL/MariaDB via PyMySQL, 5 tables with foreign keys | Parameterised queries only |
| Statuses | available / reserved / approved | ENUM column + conditional UPDATEs | Reject/cancel/expiry return to available |
| Assigned student | One student per activity | `assigned_student_id` FK to users | Admin can assign directly |
| Auth | Login + roles | scrypt hashes, random bearer tokens (hashed in DB), 15-min expiry, logout revocation | No MFA |
| Transport | HTTPS | Optional local TLS (mkcert), verified with curl and Python (11/11 over HTTPS) | Production TLS not tested; `localhost` adds ~2 s (IPv6 first) |
| Automation | Reminders | Simulated reminders, 3-attempt retry, manual review, overdue escalation, auto-release | Manual trigger, no scheduler |
| Monitoring | Health checks | `/health` with DB status (503 when MySQL is down), health/resource scripts | No alerting |
| Testing | Unit + UI | 31 API tests, 11 security checks, 8 static hardening checks, 2 widget tests; browser integration test written but not executed | Final run 2026-12-02 |

**Recommendation:** keep the current design for the course. For real use, move the API to a framework with a production server (e.g. FastAPI + Uvicorn), add a scheduler for reminders and auto-release, and deploy behind HTTPS with a least-privilege MySQL account.
