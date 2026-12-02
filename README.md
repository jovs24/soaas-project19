# Student Organization Activity Approval System (SOAAS)

Flutter Web + Python API + **MySQL**. Built across Weeks 13–17; Week 18 final portfolio in `docs/week18/`.

Student organizations reserve activity slots and the Office of Student Affairs (admin) approves them. Every activity has one of three statuses and an **assigned student**:

| Status | Meaning | Who moves it |
|---|---|---|
| **Available** | Open slot, nobody assigned | Admin creates it; returns here after reject / cancel / expiry |
| **Reserved** | A student reserved it for their organization; waiting for approval | Student reserves (becomes the assigned student), or admin assigns a student |
| **Approved** | Admin approved the reservation; the assigned student is confirmed | Admin approves (or assigns directly as approved) |

```
available ──reserve──▶ reserved ──approve──▶ approved
    ▲                     │  ▲                  │
    └─reject/cancel/expire┘  └──────revoke──────┘
```

## Architecture

```
Flutter Web (Chrome)  ──JSON over HTTP/HTTPS──▶  Python API (127.0.0.1:8091, also serves the built web app)  ──PyMySQL──▶  MySQL soaas_db
 login, dashboard,                                 auth, roles, validation,                  organizations, users,
 reserve/approve UI                                automation, event log                     activities, sessions, events
```

| Folder | Contents |
|---|---|
| `database/` | `schema.sql` (tables), `sample_data.sql` (fictional slots and organizations) |
| `backend/` | `server.py` (API), `db.py`, `seed.py` (demo accounts), `test_api.py` (31 tests), `test_security.py` (11 checks) |
| `flutter_web/` | Flutter Web client, widget test, browser integration test |
| `scripts/` | Week 16 load test, health monitor, resource monitor, MySQL backup/restore |
| `docs/week13` … `docs/week18` | Weekly design notes, plans, OpenAPI spec, demo script and evidence map |
| `evidence/` | Screenshots captured during testing (`W13_E01` … `W17_14_…`) |

## Setup (Windows + XAMPP)

**Requirements:** XAMPP (MySQL/MariaDB), Python 3.11+, Flutter SDK 3.27+, Git, VS Code, Chrome.

1. **Database.** Start MySQL in the XAMPP Control Panel. Open phpMyAdmin, then:
   - create database `soaas_db` (collation `utf8mb4_general_ci`)
   - Import `database/schema.sql`, then Import `database/sample_data.sql`
2. **Backend.**
   ```powershell
   cd backend
   py -m pip install -r requirements.txt
   # only if your MySQL root has a password:
   $env:SOAAS_DB_PASSWORD = "your-mysql-password"
   python seed.py          # asks for the admin and student demo passwords (min 8 chars)
   python server.py        # keep this window open
   ```
   Check http://127.0.0.1:8091/health → `{"ok": true, "database": "up", ...}`
3. **Flutter Web.** In a second terminal:
   ```powershell
   cd flutter_web
   flutter create . --platforms=web     # first time only; adds the web/ folder, keeps lib/
   flutter pub get
   flutter build web --release          # output: flutter_web/build/web
   ```
   The API serves the built app from the same origin, so open **http://127.0.0.1:8091/** (no CORS needed).
   For hot-reload development you can still use `flutter run -d chrome`; the API allows localhost origins.
4. **Log in.** Student `STU-0001` (Demo Student A) or admin `ADMIN-001`, using the passwords you typed in `seed.py`.

Demo accounts: `ADMIN-001` Demo OSA Admin · `STU-0001` Demo Student A (JPCS) · `STU-0002` Demo Student B (SSC) · `STU-0003` Demo Student C (ACS). All data is fictional.

## API summary

| Method / path | Role | Purpose |
|---|---|---|
| GET `/health` | public | Service + database health |
| POST `/login` · `/logout` | public · any | Bearer-token session (15 min, revocable) |
| GET `/summary` | any | Counts: total, available, reserved, approved, overdue, manual_review |
| GET `/activities?status=&mine=1` | any | List activities with assigned student |
| POST `/activities` | admin | Create an available slot (venue/time conflict check) |
| POST `/reserve` · `/cancel` · `/revise` | student | Reserve, cancel own, resubmit (version +1) |
| POST `/approve` · `/reject` · `/revoke` · `/assign` · `/deadline` | admin | Approval workflow |
| POST `/automation/run` | admin | Simulated approval reminder with retry (normal/transient/permanent) |
| POST `/automation/release-expired` | admin | Release past-date reservations that were never approved |
| GET `/events` · `/organizations` · `/students` | any · any · admin | Event log and lookups |

Full spec: `docs/week17/W17_OPENAPI.yaml`.

## Tests

```powershell
cd backend
python -m unittest -v test_api.py      # 31 tests, uses a separate soaas_test database
python test_security.py                # 11 checks against the running server
cd ..\flutter_web
flutter test                           # 2 widget tests
flutter drive --driver=test_driver/integration_test.dart --target=integration_test/app_test.dart -d web-server --browser-name=chrome --driver-port=4444 --no-headless
```
`test_security.py` reads `SOAAS_ADMIN_PASSWORD` and `SOAAS_STUDENT_PASSWORD` from the environment.

## Running on Windows with VS Code

`scripts/run/*.ps1` holds one script per check (versions, health, 401/403/400 checks, tests, workloads, backup/restore).
Open a script and use **Terminal → Run Active File**. `.vscode/tasks.json` has tasks for setup and for starting the servers.
Local secrets (MySQL password, demo account passwords) live in `backend/.env.local`, which `scripts/setup/setup_db.py`
creates with random values and Git ignores.

## Weekly guides

| Week | Focus | Guide |
|---|---|---|
| 13 | Advanced automation and scripting | `docs/week13/AUTOMATION.md` |
| 14 | Secure data exchange and encryption | `docs/week14/SECURITY.md` |
| 15 | Integration testing and security hardening | `docs/week15/TEST_PLAN.md` |
| 16 | Performance, reliability and deployment evaluation | `docs/week16/*.md` |
| 17 | Final integration, UAT and documentation | `docs/week17/*` |

Suggested Git flow: commit to `main`, then tag each week once its evidence is captured (`git tag week13-complete`, `week14-secure`, …) and push tags with `git push --tags`.

## Known limitations

Local educational prototype — not production-ready. Reminders are simulated (no real email/SMS) and triggered manually, not by a scheduler. Demo accounts only, no MFA or password recovery. HTTPS is local (mkcert) only. No rate limiting or external security audit.
