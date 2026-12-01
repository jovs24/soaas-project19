# Week 13 — Advanced Automation and Scripting (SA7)

## What is automated

| Automation | Trigger | Result recorded in `events` |
|---|---|---|
| Approval reminder | Admin → **Run reminder** on a *reserved* activity | `approval_reminder`, attempt n, success/failed |
| Overdue escalation | Same trigger when the approval deadline has passed | `overdue_escalation` instead of `approval_reminder` |
| Bounded retry | Delivery fails | Retries up to **3 attempts** with increasing back-off |
| Manual review | All 3 attempts fail | `manual_review`, status `open`, "max 3 attempts reached; human follow-up needed" |
| Version update | Student → **Revise** | `version_update`, "v2 resubmitted" |
| Auto-release | Admin → **Release expired** | Reserved slots whose date passed go back to `available` (`auto_released`) |
| Progress summary | Dashboard / `GET /summary` | Status counts, overdue count, manual-review count |

Delivery is **simulated**: no email or SMS leaves the machine. This keeps the tests repeatable.

## Retry rule

| Mode | Attempt 1 | Attempt 2 | Attempt 3 | Final result |
|---|---|---|---|---|
| normal | success | — | — | success, recovered=false |
| transient | failed ("simulated dependency unavailable") | success | — | success, recovered=true |
| permanent | failed | failed | failed | manual_review |

Event fields: `event_id, activity_id, event_type, attempt, status, detail, created_at, actor`.

## Evidence capture steps (W13_E01 – W13_E17)

| ID | What to do | What to screenshot |
|---|---|---|
| E01 | Open the project in VS Code | Explorer showing `backend/server.py`, `flutter_web/lib/main.dart`, `database/schema.sql`, README |
| E02 | Run `python server.py`, open `/health` | `{"ok": true, "database": "up"}` |
| E03 | phpMyAdmin → `soaas_db` | The 5 tables and the `activities` rows (all *available*) |
| E04 | Build the web app, open http://127.0.0.1:8091, log in as STU-0001 | Dashboard with summary chips and available slots |
| E05 | Reserve slot #1 (choose JPCS, enter purpose) | Card shows **RESERVED**, assigned student Demo Student A, v1 |
| E06 | Log in as ADMIN-001, **Run reminder → Normal** | Status line: approval_reminder; attempts 1; success |
| E07 | **Run reminder → Transient failure test** | attempts 2; recovered true; event log shows failed then success |
| E08 | **Run reminder → Permanent failure test** | attempts 3; manual_review; event log entries |
| E09 | **Set deadline** to a past date, then Normal reminder | event_type overdue_escalation |
| E10 | As STU-0001 **Revise** the purpose | v2 on the card; `version_update` event |
| E11 | As admin **Approve** #1 | Card shows **APPROVED**, approved by Demo OSA Admin |
| E12 | Summary chips / `GET /summary` | Counts match the list |
| E13 | Reserve with an empty purpose | "Organization and purpose are required" — no change |
| E14 | As student, call an admin action from PowerShell (below) | `403` printed; no admin buttons in the student UI |
| E15 | Event log page (receipt icon) | Structured events with all fields |
| E16 | Chrome DevTools mobile (393×852) | Dashboard readable on a phone-size screen |
| E17 | GitHub repository page | Repository, branch and commit SHA |

PowerShell for E14 (prints only the status code, never the token):

```powershell
$body = @{ id_number = 'STU-0001'; password = $env:SOAAS_STUDENT_PASSWORD } | ConvertTo-Json
$login = Invoke-RestMethod -Method Post -Uri http://127.0.0.1:8091/login -ContentType 'application/json' -Body $body
try { Invoke-RestMethod -Method Post -Uri http://127.0.0.1:8091/approve -ContentType 'application/json' `
        -Headers @{ Authorization = "Bearer $($login.token)" } -Body '{"activity_id":1}' }
catch { $_.Exception.Response.StatusCode.value__ }
```

Record **actual** results only. If something fails, write FAIL and what you saw.
