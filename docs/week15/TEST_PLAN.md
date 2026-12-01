# Week 15 — Integration Testing and Security Hardening (IA6)

## Requirements-to-test traceability

| ID | Requirement | Automated tests | Manual browser evidence |
|---|---|---|---|
| R01 | Admin creates available slots; venue/time conflicts rejected | T08, T28 | E13 |
| R02 | Authentication and role authorization | T02–T06, T24, T25 | E12, E16, E21 |
| R03 | Reserve → assigned student; no double booking | T14, T15 | E13, E14 |
| R04 | Approve / reject / assign workflow | T18, T22, T29 | E17 |
| R05 | Automation: reminder, retry, manual review, overdue | T19–T21 | E18 |
| R06 | Revision increments proposal version | T17 | E19 |
| R07 | Input types, lengths, formats, content type | T07, T09–T13, T23 | E20 |
| R08 | Ownership and privacy between students | T16, T30 | — |
| R09 | Privacy-conscious logs | T26 | log file |
| R10 | Local CORS preflight only | T27 | Flutter in Chrome |
| R11 | Flutter states | widget tests, integration test | E11–E21 |

## Automated API suite — `backend/test_api.py` (31 cases)

| ID | Condition | Expected |
|---|---|---|
| T01 | Health | 200, database up |
| T02 | Missing token | 401 |
| T03 | Wrong password | 401 |
| T04 | Student summary | 200 |
| T05 | Student approves | 403 |
| T06 | Tampered token | 401 |
| T07 | Blank purpose | 400 |
| T08 | Title exactly 150 chars | 201 |
| T09 | Title 151 chars | 400 |
| T10 | Numeric title | 400 |
| T11 | Object as purpose | 400 |
| T12 | text/plain body | 400 |
| T13 | Invalid date 2026-13-45 | 400 |
| T14 | Reserve available slot | 200, reserved, assigned student |
| T15 | Second student reserves same slot | 409 |
| T16 | Cancel another student's reservation | 403 |
| T17 | Revise | version 2 |
| T18 | Admin approves | approved, approver recorded |
| T19 | Transient failure | 2 attempts, recovered |
| T20 | Permanent failure | 3 attempts, manual_review event |
| T21 | Past deadline | overdue_escalation |
| T22 | Reject | back to available, student cleared |
| T23 | String activity_id | 400 |
| T24 | Logout, reuse token | 200 then 401 |
| T25 | Expired session | 401 |
| T26 | Query-string marker | not written to log |
| T27 | OPTIONS from localhost / foreign origin | 204 / 403 |
| T28 | Overlapping venue booking | 409 |
| T29 | Admin assigns student as approved | approved, assigned student |
| T30 | Student views other's reservation | purpose hidden, name visible |
| T31 | Static-file path traversal (`/../backend/.env.local`, encoded `%2e%2e`) | 404, file not served |

Run: `cd backend; python -m unittest -v test_api.py` (or `scripts/run/20_api_tests.ps1`) — needs MySQL running; it builds a throw-away `soaas_test` database.

## Hardening already in the code

| Fix | Change | Test |
|---|---|---|
| H01 | Strict string/int types and max lengths | T07–T11, T23 |
| H02 | JSON Content-Type required; 16 KB body limit (413) | T12 |
| H03 | Request log = method + path + status only | T26 |
| H04 | Every DB connection closed via context manager (commit/rollback) | `db.connect()` |
| H05 | Conditional UPDATE prevents double booking (race-safe) | T15 |
| H06 | Ownership checks and hidden purpose for other students | T16, T30 |
| H07 | CORS limited to localhost origins | T27 |

> If you want a "defect → fix → retest" record like the reference, run the suite once **before** a fix on a branch (e.g. temporarily remove a check), record the FAIL, restore the fix and re-run. Only record what you actually ran.

## Manual browser workflow (E12–E21)

E12 student login · E13 reserve slot · E14 refresh, record persists · E15 logout · E16 admin login with admin controls · E17 approve (or assign) · E18 run reminder · E19 student revision v2 · E20 blank purpose rejected · E21 wrong password rejected.
