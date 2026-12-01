# Week 17 — User Acceptance Test Plan

**System:** Student Organization Activity Approval System (SOAAS)
**Goal:** confirm that students can reserve activity slots and the admin can approve them, with correct statuses (available / reserved / approved) and assigned student.
**Scope:** local build only (Flutter Web in Chrome, Python API, MySQL), fictional data.
**Location / schedule:** Joven's Windows laptop (local build), December 1–2, 2026. **Instructor approval:** not obtained — no approval record is attached, so none is claimed.

## Roles

| Role | Account | Responsibility |
|---|---|---|
| Student officer | STU-0001, STU-0002 | Reserve, revise, cancel |
| OSA admin | ADMIN-001 | Create slots, approve/reject, assign, run reminders |
| Evaluator | Claude (AI operator) at Joven D. Margen's direction | Executed scenarios on Joven's computer and recorded actual results |
| Observer / instructor | none present | No independent observer; results are not independently confirmed |

## Acceptance criteria

| ID | Criterion |
|---|---|
| AC1 | A reserved slot shows the assigned student and organization within one refresh |
| AC2 | A slot cannot be reserved by two students |
| AC3 | Only the admin can approve, reject, assign or run reminders (server returns 403 otherwise) |
| AC4 | Approved slots show who approved and when |
| AC5 | Invalid input is rejected with a clear message and no data change |
| AC6 | If the API is down the app shows an error and recovers after restart |
| AC7 | Usable at desktop width and at 393×852 mobile width |

## Scenarios (controlled data)

| ID | Role | Steps | Expected | Criterion |
|---|---|---|---|---|
| UAT-01 | Student | Log in as STU-0001 | Dashboard, "Data loaded (authorized session)" | AC7 |
| UAT-02 | Admin | Create slot "UAT Seminar", Function Hall, future date, 13:00–15:00 | New card AVAILABLE | AC5 |
| UAT-03 | Student | Reserve "UAT Seminar" for JPCS with purpose | RESERVED, assigned Demo Student A, v1 | AC1 |
| UAT-04 | Student B | Try to reserve the same slot | No Reserve button / 409 | AC2 |
| UAT-05 | Admin | Run reminder (normal) | approval_reminder success in event log | — |
| UAT-06 | Admin | Approve with remark | APPROVED, approved by Demo OSA Admin | AC4 |
| UAT-07 | Student | Call `/approve` with a student token | 403 | AC3 |
| UAT-08 | Student | Reserve with blank purpose | Error, no change | AC5 |
| UAT-09 | Any | Stop backend, Refresh, restart, Refresh | Error shown, then data loads | AC6 |
| UAT-10 | Any | DevTools 393×852 | Cards and buttons readable, no horizontal overflow | AC7 |

## Observation record

Executed by Claude (AI operator) at Joven D. Margen's direction on the local build. No independent evaluator or instructor observed the session.

| ID | Date/time (PHT) | Evaluator | Actual result | PASS / FAIL / PARTIAL | Notes |
|---|---|---|---|---|---|
| UAT-01 | 2026-12-01 evening | Claude for Joven | STU-0001 and STU-0002 logged in; "Data loaded (authorized session)" | PASS | W15_E12, W17_06_A |
| UAT-02 | not run in UI | — | Slot creation was not executed through the UI; the API path is covered by automated tests T08 (title 150 chars → 201) and T28 (venue conflict → 409), 31/31 on 2026-12-02 | PARTIAL | An attempt on 2026-12-02 04:45 was abandoned because the browser pane did not take input reliably; nothing was saved |
| UAT-03 | 2026-12-01 19:53:01 | Claude for Joven | STU-0002 reserved #3 Computer Lab Workshop for SSC ("UAT-03: SSC officers leadership workshop"): RESERVED, assigned Demo Student B (STU-0002) - SSC, v1 | PASS | Used existing slot #3 instead of a new "UAT Seminar" slot (see UAT-02); W17_06_A |
| UAT-04 | 2026-12-01 evening | Claude for Joven | Slots held by another student show no Reserve button (W17_08_C); API double booking returns 409 (T15) | PASS | UI shows no Reserve action; 409 proven by T15 |
| UAT-05 | 2026-12-01 19:50:57 | Claude for Joven | Normal reminder on #2: event #15 approval_reminder success, "simulated notification recorded (not externally sent)" | PASS | W17_06_C, W15_E18 |
| UAT-06 | 2026-12-01 19:54:28 | Claude for Joven | Admin approved #3 with remark "UAT-06: approved by OSA": APPROVED, "Approved by Demo OSA Admin on 2026-12-01 19:54:28"; event #18 | PASS | W17_06_B |
| UAT-07 | 2026-12-02 | Claude for Joven | Student token POST /approve → HTTP 403 "Admin role required"; no token → 401 | PASS | W17_08_A/B |
| UAT-08 | 2026-12-01 evening | Claude for Joven | Blank purpose: "Organization and purpose are required"; #3 stayed AVAILABLE | PASS | W17_07_A |
| UAT-09 | 2026-12-02 04:28–04:31 | Claude for Joven | API stopped → "Could not reach the API: ClientException: Failed to fetch"; restarted → "Data loaded" | PASS | W16_E12 (same run) |
| UAT-10 | 2026-12-01 evening | Claude for Joven | 393×852: chips, filters, cards and buttons readable, no horizontal overflow | PASS | App-bar title shortened with "…" (cosmetic); W17_05_B |

## Findings and retests

| Finding | Observed in | Action | Retest result | Status |
|---|---|---|---|---|
| F1 `flutter analyze`: 3 infos — 'package:flutter/material.dart' is deprecated, use package:material_ui | Final regression, 2026-12-02 04:48 | Added `material_ui: ^1.12.0`; switched the import in main.dart, widget_test.dart and app_test.dart | `flutter analyze`: No issues found; `flutter test`: +2 all passed; web rebuilt | Closed |
| F2 Mobile app-bar title shortened ("Activity Approval Syste…") | UAT-10 | Accepted: intentional ellipsis, no content lost | — | Accepted |
| F3 About 2 s per request when using `localhost` | Week 14 HTTPS tests | Documented; clients use 127.0.0.1 | Load tests via 127.0.0.1: p95 ≤ 62 ms | Open (documented) |
| F4 UAT-02 not executed through the UI | UAT-02 | Covered by automated API tests only | T08, T28 pass | Open |
| F5 No independent evaluator or instructor approval | Whole session | Recorded honestly in this plan | — | Open |
