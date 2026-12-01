# Week 16 — Environment Comparison

| Area | Local development (tested) | Production (not tested) |
|---|---|---|
| API server | Python `ThreadingHTTPServer` on 127.0.0.1:8091 | WSGI/ASGI server behind a reverse proxy (e.g. Nginx) |
| Transport | HTTP, or HTTPS with mkcert localhost certificate | HTTPS with a CA-issued certificate, HSTS |
| Database | XAMPP MySQL/MariaDB, `root` account | Managed MySQL, least-privilege app account, backups |
| Frontend | `flutter build web --release`, served by the API on the same origin (127.0.0.1:8091) | Static files on a CDN / web server over HTTPS |
| Secrets | Random demo passwords in untracked `backend/.env.local` | Secret manager / protected env config |
| Monitoring | `health_monitor.py`, `resource_monitor.ps1` | Uptime monitor, centralized logs, alerts |
| Notifications | Simulated (event log only) | Email/SMS provider with retries |
| Data | Fictional demo records | Real student data — needs privacy compliance (RA 10173 Data Privacy Act) |

Versions actually used (scripts/run/01_versions.ps1, 2026-12-02 04:36; the 04:33 run printed PyMySQL 1.4.6, which is the library's fixed mysqlclient-compatibility string, so the script now reads the installed package version): Windows 11 Home Single Language 10.0.26100; Python 3.14.3; PyMySQL 1.1.1; Git 2.55.0.windows.5; MariaDB 10.4.32 (XAMPP); Chrome 158.0.8127.37; Flutter 3.50.1 stable (Dart 3.14.0, DevTools 2.61.0).

Measured differences seen locally: HTTPS via `localhost` added about 2 s per request (IPv6 `::1` tried first, API listens on IPv4 only); with MySQL stopped, `/health` answered 503 `database: down` after about 2 s and recovered to 200 once MySQL restarted.
