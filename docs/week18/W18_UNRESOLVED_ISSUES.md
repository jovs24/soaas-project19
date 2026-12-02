# Week 18 — Unresolved Issues and Residual Risks

| ID | Issue | Impact | Status / mitigation |
|---|---|---|---|
| U1 | Flutter browser integration test (integration_test/app_test.dart) not executed | Browser flow is covered by manual UAT and widget tests only | Script ready: scripts/run/29_integration_test.ps1 |
| U2 | UAT had no independent evaluator; instructor UAT approval not obtained | Results not independently confirmed | Recorded honestly in W17_UAT_PLAN.md |
| U3 | UAT-02 (admin creates slot) not executed through the UI | UI path for slot creation unverified in UAT | Covered by API tests T08, T28 |
| U4 | `localhost` adds about 2 s per request (IPv6 tried first) | Slower HTTPS via localhost | Use 127.0.0.1; or listen on both IPv4 and IPv6 |
| U5 | HTTPS only with a local mkcert certificate; Claude browser pane does not trust it | No production TLS | Production needs a CA certificate behind a reverse proxy |
| U6 | Reminders are simulated; no scheduler | No real notifications; automation runs on demand | Add a scheduler and an email provider |
| U7 | Standard-library HTTP server, MySQL root account in development | Not built for production load or least privilege | FastAPI/Uvicorn + least-privilege DB user for real use |
| U8 | Mobile app-bar title is shortened ("Activity Approval Syste…") | Cosmetic | Accepted |

The system is a local course prototype. Production readiness is **not** claimed.
