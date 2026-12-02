# Week 18 — Demonstration Script (about 10 minutes)

**Build:** tag `week17-final` (commit 682f0f8), `main` branch. **Data:** fictional demo accounts and slots only.
**Before the defense:** start MySQL in XAMPP → VS Code task "10 Run: API server (HTTP)" → open http://127.0.0.1:8091/ in Chrome.
Passwords are in the untracked `backend/.env.local`; never show that file on screen.

| # | Time | Action | What the audience should see | Fallback evidence if it fails live |
|---|---|---|---|---|
| 1 | 0:00 | `scripts/run/10_health.ps1` | `{"ok": true, "database": "up"}`, HTTP 200 | W16_E04 |
| 2 | 0:45 | Log in as STU-0001 | "Signed in as Demo Student A (student)", status chips, cards | W15_E12 |
| 3 | 1:30 | Reserve an AVAILABLE slot with a purpose | Card turns RESERVED, assigned student + organization, v1 | W15_E13, W17_06_A |
| 4 | 2:30 | Try Reserve with a blank purpose | "Organization and purpose are required", no change | W17_07_A |
| 5 | 3:00 | Log out, log in as ADMIN-001 | Admin controls: New slot, Approve/Reject/Assign, Run reminder | W15_E16 |
| 6 | 3:45 | Run reminder (normal) on the reserved slot, open Event log | approval_reminder success, "simulated … not externally sent" | W15_E18, W17_06_C |
| 7 | 4:30 | Approve with a remark | APPROVED, "Approved by Demo OSA Admin on …" | W15_E17, W17_06_B |
| 8 | 5:15 | `scripts/run/12_student_403.ps1` and `11_no_token_401.ps1` | 403 Admin role required; 401 Authentication required | W17_08_A/B |
| 9 | 6:00 | `scripts/run/28_stop_api_server.ps1`, press Refresh in the app | "Could not reach the API: … Failed to fetch" | W16_E12b |
| 10 | 6:45 | Restart task 10, press Refresh | "Data loaded (authorized session)" without logging in again | W16_E12c |
| 11 | 7:30 | `scripts/run/20_api_tests.ps1` | "Ran 31 tests … OK" | W17_14_A |
| 12 | 8:30 | Show GitHub main (682f0f8) and the evidence index | Tags week13-complete … week17-final | W17_14_E |
| — | 9:00 | Questions | | |

**Fallback plan:** if Chrome, MySQL or the API fails during the defense, say what failed, show the matching fallback screenshot from the table, and do not edit evidence during the defense.
