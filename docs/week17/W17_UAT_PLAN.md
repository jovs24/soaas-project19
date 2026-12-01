# Week 17 — User Acceptance Test Plan

**System:** Student Organization Activity Approval System (SOAAS)
**Goal:** confirm that students can reserve activity slots and the admin can approve them, with correct statuses (available / reserved / approved) and assigned student.
**Scope:** local build only (Flutter Web in Chrome, Python API, MySQL), fictional data.
**Location / schedule:** ____________________ **Instructor approval:** approved / pending / not obtained (circle one; attach proof if approved)

## Roles

| Role | Account | Responsibility |
|---|---|---|
| Student officer | STU-0001, STU-0002 | Reserve, revise, cancel |
| OSA admin | ADMIN-001 | Create slots, approve/reject, assign, run reminders |
| Evaluator | (name) | Executes scenarios, records actual results |
| Observer / instructor | (name) | Confirms results |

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

## Observation record (fill in during the session)

| ID | Date/time | Evaluator | Actual result | PASS / FAIL / PARTIAL | Notes |
|---|---|---|---|---|---|
| UAT-01 | | | | | |
| UAT-02 | | | | | |
| UAT-03 | | | | | |
| UAT-04 | | | | | |
| UAT-05 | | | | | |
| UAT-06 | | | | | |
| UAT-07 | | | | | |
| UAT-08 | | | | | |
| UAT-09 | | | | | |
| UAT-10 | | | | | |

## Findings and retests

| Finding | Observed in | Action | Retest result | Status |
|---|---|---|---|---|
| | | | | |
