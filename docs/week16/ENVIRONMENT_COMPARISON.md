# Week 16 — Environment Comparison

| Area | Local development (tested) | Production (not tested) |
|---|---|---|
| API server | Python `ThreadingHTTPServer` on 127.0.0.1:8091 | WSGI/ASGI server behind a reverse proxy (e.g. Nginx) |
| Transport | HTTP, or HTTPS with mkcert localhost certificate | HTTPS with a CA-issued certificate, HSTS |
| Database | XAMPP MySQL/MariaDB, `root` account | Managed MySQL, least-privilege app account, backups |
| Frontend | `flutter run -d chrome` dev server | `flutter build web` served as static files |
| Secrets | Environment variables in the terminal | Secret manager / protected env config |
| Monitoring | `health_monitor.py`, `resource_monitor.ps1` | Uptime monitor, centralized logs, alerts |
| Notifications | Simulated (event log only) | Email/SMS provider with retries |
| Data | Fictional demo records | Real student data — needs privacy compliance (RA 10173 Data Privacy Act) |

Record the versions you actually used: Windows ____, Python ____, Flutter ____, MySQL/MariaDB ____, Chrome ____.
