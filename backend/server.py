"""
Student Organization Activity Approval System (SOAAS) - JSON API
Python standard library HTTP server + MySQL (PyMySQL).

Weeks covered
  13  automation: approval reminders, bounded retry (max 3), manual review,
      overdue escalation, auto-release of expired reservations, event log
  14  login, hashed passwords (scrypt), bearer tokens with expiry/revocation,
      server-side roles (401/403), optional local HTTPS
  15  strict input types/lengths, JSON content type, request size limit,
      path-only request logging, closed DB connections, localhost CORS

Run:  python server.py            (HTTP on 127.0.0.1:8091)
      set SOAAS_TLS_CERT / SOAAS_TLS_KEY for HTTPS
"""
import hashlib
import hmac
import json
import logging
import mimetypes
import os
import secrets
import ssl
import sys
import time
from datetime import date, datetime, timedelta
from datetime import time as dtime
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import parse_qs, urlparse

import local_env  # noqa: F401  (loads backend/.env.local if present)
import db

# ---------------------------------------------------------------------------
# Configuration
# ---------------------------------------------------------------------------
MODE = "soaas-api"
HOST = os.environ.get("SOAAS_HOST", "127.0.0.1")
PORT = int(os.environ.get("SOAAS_PORT", "8091"))
SESSION_SECONDS = int(os.environ.get("SOAAS_SESSION_SECONDS", "900"))
RETRY_BACKOFF = float(os.environ.get("SOAAS_RETRY_BACKOFF", "0.2"))
REVIEW_LEAD_DAYS = int(os.environ.get("SOAAS_REVIEW_LEAD_DAYS", "2"))
TLS_CERT = os.environ.get("SOAAS_TLS_CERT")
TLS_KEY = os.environ.get("SOAAS_TLS_KEY")
MAX_BODY_BYTES = 16 * 1024
MAX_ATTEMPTS = 3
ALLOWED_ORIGIN_HOSTS = {"localhost", "127.0.0.1"}
# Built Flutter Web app served from the same origin as the API (no CORS needed in the browser)
WEB_DIR = os.path.realpath(os.environ.get("SOAAS_WEB_DIR", os.path.join(
    os.path.dirname(os.path.abspath(__file__)), "..", "flutter_web", "build", "web")))
STATUSES = ("available", "reserved", "approved")

LOG_DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "logs")
os.makedirs(LOG_DIR, exist_ok=True)
log = logging.getLogger("soaas")
if not log.handlers:
    log.setLevel(logging.INFO)
    fmt = logging.Formatter("%(asctime)s %(levelname)s %(message)s")
    for handler in (logging.StreamHandler(sys.stderr),
                    logging.FileHandler(os.path.join(LOG_DIR, "server.log"), encoding="utf-8")):
        handler.setFormatter(fmt)
        log.addHandler(handler)


# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------
class ApiError(Exception):
    def __init__(self, status, message):
        super().__init__(message)
        self.status = status
        self.message = message


def now():
    return datetime.now().replace(microsecond=0)


def today():
    return date.today()


def hash_password(password, salt=None):
    salt = salt or secrets.token_bytes(16)
    digest = hashlib.scrypt(password.encode("utf-8"), salt=salt, n=2 ** 14, r=8, p=1, dklen=32)
    return f"scrypt$16384$8$1${salt.hex()}${digest.hex()}"


def verify_password(password, stored):
    try:
        _, n, r, p, salt_hex, hash_hex = stored.split("$")
        digest = hashlib.scrypt(password.encode("utf-8"), salt=bytes.fromhex(salt_hex),
                                n=int(n), r=int(r), p=int(p), dklen=len(hash_hex) // 2)
        return hmac.compare_digest(digest.hex(), hash_hex)
    except (ValueError, TypeError):
        return False


def token_hash(token):
    return hashlib.sha256(token.encode("utf-8")).hexdigest()


def as_date(value):
    if value is None or isinstance(value, date) and not isinstance(value, datetime):
        return value
    if isinstance(value, datetime):
        return value.date()
    return date.fromisoformat(str(value)[:10])


def fmt_time(value):
    if value is None:
        return None
    if isinstance(value, timedelta):           # PyMySQL returns TIME as timedelta
        minutes = int(value.total_seconds()) // 60
        return f"{minutes // 60:02d}:{minutes % 60:02d}"
    if isinstance(value, dtime):
        return value.strftime("%H:%M")
    return str(value)[:5]


def fmt_dt(value):
    if value is None:
        return None
    if isinstance(value, (datetime, date)):
        return value.isoformat(sep=" ") if isinstance(value, datetime) else value.isoformat()
    return str(value)


# --- input validation (Week 15: strict types, lengths, formats) -------------
def req_str(body, key, max_len, required=True):
    value = body.get(key)
    if value is None or (isinstance(value, str) and value.strip() == ""):
        if required:
            raise ApiError(400, f"{key} is required")
        return None
    if not isinstance(value, str):
        raise ApiError(400, f"{key} must be text")
    value = value.strip()
    if len(value) > max_len:
        raise ApiError(400, f"{key} max {max_len} characters")
    return value


def req_int(body, key, required=True):
    value = body.get(key)
    if value is None:
        if required:
            raise ApiError(400, f"{key} is required")
        return None
    if isinstance(value, bool) or not isinstance(value, int) or value < 1:
        raise ApiError(400, f"{key} must be a positive integer")
    return value


def req_date(body, key):
    raw = req_str(body, key, 10)
    try:
        return date.fromisoformat(raw)
    except ValueError:
        raise ApiError(400, f"{key} must be a date in YYYY-MM-DD format")


def req_time(body, key):
    raw = req_str(body, key, 8)
    try:
        return datetime.strptime(raw[:5], "%H:%M").strftime("%H:%M:00")
    except ValueError:
        raise ApiError(400, f"{key} must be a time in HH:MM format")


def req_choice(body, key, choices):
    value = req_str(body, key, 20)
    if value not in choices:
        raise ApiError(400, f"{key} must be one of: {', '.join(choices)}")
    return value


# ---------------------------------------------------------------------------
# Data access
# ---------------------------------------------------------------------------
ACTIVITY_SELECT = """
    SELECT a.*, s.full_name AS student_name, s.id_number AS student_id_number,
           o.acronym AS org_acronym, o.org_name, ap.full_name AS approver_name
    FROM activities a
    LEFT JOIN users s ON s.user_id = a.assigned_student_id
    LEFT JOIN organizations o ON o.org_id = a.org_id
    LEFT JOIN users ap ON ap.user_id = a.approved_by
"""


def activity_json(row, viewer=None):
    data = {
        "activity_id": row["activity_id"],
        "title": row["title"],
        "description": row["description"],
        "venue": row["venue"],
        "activity_date": fmt_dt(as_date(row["activity_date"])),
        "start_time": fmt_time(row["start_time"]),
        "end_time": fmt_time(row["end_time"]),
        "status": row["status"],
        "assigned_student_id": row["assigned_student_id"],
        "assigned_student": row.get("student_name"),
        "assigned_student_id_number": row.get("student_id_number"),
        "org_id": row["org_id"],
        "org_acronym": row.get("org_acronym"),
        "purpose": row["purpose"],
        "proposal_version": row["proposal_version"],
        "reserved_at": fmt_dt(row["reserved_at"]),
        "approval_deadline": fmt_dt(as_date(row["approval_deadline"])),
        "approved_by": row.get("approver_name"),
        "approved_at": fmt_dt(row["approved_at"]),
        "remarks": row["remarks"],
    }
    # Students only see the purpose/remarks/ID number of their own reservations
    if viewer and viewer["role"] == "student" and row["assigned_student_id"] != viewer["user_id"]:
        data["purpose"] = None
        data["remarks"] = None
        data["assigned_student_id_number"] = None
    return data


def load_activity(conn, activity_id):
    row = db.one_row(conn, ACTIVITY_SELECT + " WHERE a.activity_id = %s", (activity_id,))
    if not row:
        raise ApiError(404, "Activity not found")
    return row


def add_event(conn, activity_id, user_id, event_type, status, detail=None, attempt=1):
    db.execute(conn,
               "INSERT INTO events (activity_id, user_id, event_type, attempt, status, detail, created_at) "
               "VALUES (%s, %s, %s, %s, %s, %s, %s)",
               (activity_id, user_id, event_type, attempt, status, (detail or "")[:255] or None, now()))


CLEAR_RESERVATION = ("status='available', assigned_student_id=NULL, org_id=NULL, purpose=NULL, "
                     "proposal_version=0, reserved_at=NULL, approval_deadline=NULL, "
                     "approved_by=NULL, approved_at=NULL")


def default_deadline(activity_date):
    deadline = as_date(activity_date) - timedelta(days=REVIEW_LEAD_DAYS)
    return max(deadline, today())


# ---------------------------------------------------------------------------
# Route handlers: each returns (http_status, payload)
# ---------------------------------------------------------------------------
def h_health(req, user, body, query):
    database = "up"
    try:
        with db.connect() as conn:
            db.one_row(conn, "SELECT 1 AS ok")
    except Exception:
        database = "down"
    payload = {"ok": database == "up", "mode": MODE, "database": database,
               "transport": "https" if TLS_CERT else "http-local-only", "time": fmt_dt(now())}
    return (200 if database == "up" else 503), payload


def h_login(req, user, body, query):
    id_number = req_str(body, "id_number", 30)
    password = req_str(body, "password", 128)
    with db.connect() as conn:
        row = db.one_row(conn, "SELECT * FROM users WHERE id_number = %s AND is_active = 1", (id_number,))
        if not row or not verify_password(password, row["password_hash"]):
            raise ApiError(401, "Invalid credentials")
        token = secrets.token_urlsafe(32)
        created = now()
        db.execute(conn, "INSERT INTO sessions (token_hash, user_id, created_at, expires_at) VALUES (%s, %s, %s, %s)",
                   (token_hash(token), row["user_id"], created, created + timedelta(seconds=SESSION_SECONDS)))
    return 200, {"ok": True, "token": token, "expires_in": SESSION_SECONDS, "user": public_user(row)}


def public_user(row):
    return {"user_id": row["user_id"], "id_number": row["id_number"], "full_name": row["full_name"],
            "role": row["role"], "org_id": row["org_id"]}


def h_logout(req, user, body, query):
    with db.connect() as conn:
        db.execute(conn, "UPDATE sessions SET revoked_at = %s WHERE token_hash = %s", (now(), user["_token_hash"]))
    return 200, {"ok": True, "message": "Logged out"}


def h_me(req, user, body, query):
    return 200, {"ok": True, "user": public_user(user)}


def h_organizations(req, user, body, query):
    with db.connect() as conn:
        rows = db.all_rows(conn, "SELECT org_id, org_name, acronym, adviser FROM organizations ORDER BY acronym")
    return 200, {"ok": True, "organizations": rows}


def h_students(req, user, body, query):
    with db.connect() as conn:
        rows = db.all_rows(conn, "SELECT user_id, id_number, full_name, course, year_level, org_id "
                                 "FROM users WHERE role = 'student' AND is_active = 1 ORDER BY full_name")
    return 200, {"ok": True, "students": rows}


def h_list_activities(req, user, body, query):
    status = (query.get("status") or [""])[0]
    mine = (query.get("mine") or [""])[0] == "1"
    where, params = [], []
    if status:
        if status not in STATUSES:
            raise ApiError(400, "status must be available, reserved or approved")
        where.append("a.status = %s")
        params.append(status)
    if mine:
        where.append("a.assigned_student_id = %s")
        params.append(user["user_id"])
    sql = ACTIVITY_SELECT + (" WHERE " + " AND ".join(where) if where else "") + \
        " ORDER BY a.activity_date, a.start_time, a.activity_id"
    with db.connect() as conn:
        rows = db.all_rows(conn, sql, tuple(params))
    return 200, {"ok": True, "activities": [activity_json(r, user) for r in rows]}


def h_create_activity(req, user, body, query):
    title = req_str(body, "title", 150)
    venue = req_str(body, "venue", 120)
    description = req_str(body, "description", 1000, required=False)
    activity_date = req_date(body, "activity_date")
    start_time = req_time(body, "start_time")
    end_time = req_time(body, "end_time")
    if end_time <= start_time:
        raise ApiError(400, "end_time must be later than start_time")
    if activity_date < today():
        raise ApiError(400, "activity_date cannot be in the past")
    with db.connect() as conn:
        clash = db.one_row(conn,
                           "SELECT title FROM activities WHERE venue = %s AND activity_date = %s "
                           "AND start_time < %s AND end_time > %s",
                           (venue, activity_date, end_time, start_time))
        if clash:
            raise ApiError(409, f"Schedule conflict with '{clash['title']}' at {venue}")
        _, new_id = db.execute(conn,
                               "INSERT INTO activities (title, description, venue, activity_date, start_time, "
                               "end_time, status, created_by, created_at) VALUES (%s,%s,%s,%s,%s,%s,'available',%s,%s)",
                               (title, description, venue, activity_date, start_time, end_time, user["user_id"], now()))
        add_event(conn, new_id, user["user_id"], "activity_created", "success", f"{title} at {venue}")
        row = load_activity(conn, new_id)
    return 201, {"ok": True, "activity": activity_json(row, user)}


def h_reserve(req, user, body, query):
    activity_id = req_int(body, "activity_id")
    org_id = req_int(body, "org_id")
    purpose = req_str(body, "purpose", 500)
    with db.connect() as conn:
        row = load_activity(conn, activity_id)
        if as_date(row["activity_date"]) < today():
            raise ApiError(400, "This activity date has already passed")
        if not db.one_row(conn, "SELECT org_id FROM organizations WHERE org_id = %s", (org_id,)):
            raise ApiError(400, "org_id does not exist")
        count, _ = db.execute(conn,
                              "UPDATE activities SET status='reserved', assigned_student_id=%s, org_id=%s, purpose=%s, "
                              "proposal_version=1, reserved_at=%s, approval_deadline=%s, remarks=NULL "
                              "WHERE activity_id=%s AND status='available'",
                              (user["user_id"], org_id, purpose, now(), default_deadline(row["activity_date"]),
                               activity_id))
        if count == 0:
            raise ApiError(409, "Activity is not available")
        add_event(conn, activity_id, user["user_id"], "reserved", "success", f"Reserved by {user['full_name']}")
        row = load_activity(conn, activity_id)
    return 200, {"ok": True, "activity": activity_json(row, user)}


def own_reserved(conn, user, activity_id):
    row = load_activity(conn, activity_id)
    if row["assigned_student_id"] != user["user_id"]:
        raise ApiError(403, "You can only change your own reservation")
    if row["status"] != "reserved":
        raise ApiError(409, "Only reserved (pending) activities can be changed")
    return row


def h_cancel(req, user, body, query):
    activity_id = req_int(body, "activity_id")
    with db.connect() as conn:
        own_reserved(conn, user, activity_id)
        db.execute(conn, f"UPDATE activities SET {CLEAR_RESERVATION} WHERE activity_id=%s", (activity_id,))
        add_event(conn, activity_id, user["user_id"], "cancelled", "success", "Cancelled by student")
        row = load_activity(conn, activity_id)
    return 200, {"ok": True, "activity": activity_json(row, user)}


def h_revise(req, user, body, query):
    activity_id = req_int(body, "activity_id")
    purpose = req_str(body, "purpose", 500)
    with db.connect() as conn:
        row = own_reserved(conn, user, activity_id)
        version = row["proposal_version"] + 1
        db.execute(conn, "UPDATE activities SET purpose=%s, proposal_version=%s WHERE activity_id=%s",
                   (purpose, version, activity_id))
        add_event(conn, activity_id, user["user_id"], "version_update", "success", f"v{version} resubmitted")
        row = load_activity(conn, activity_id)
    return 200, {"ok": True, "activity": activity_json(row, user)}


def h_approve(req, user, body, query):
    activity_id = req_int(body, "activity_id")
    remarks = req_str(body, "remarks", 255, required=False)
    with db.connect() as conn:
        row = load_activity(conn, activity_id)
        if row["status"] != "reserved":
            raise ApiError(409, "Only reserved activities can be approved")
        db.execute(conn, "UPDATE activities SET status='approved', approved_by=%s, approved_at=%s, remarks=%s "
                         "WHERE activity_id=%s", (user["user_id"], now(), remarks, activity_id))
        add_event(conn, activity_id, user["user_id"], "approved", "success",
                  f"Assigned student: {row['student_name']}")
        row = load_activity(conn, activity_id)
    return 200, {"ok": True, "activity": activity_json(row, user)}


def h_reject(req, user, body, query):
    activity_id = req_int(body, "activity_id")
    remarks = req_str(body, "remarks", 255, required=False) or "Rejected"
    with db.connect() as conn:
        row = load_activity(conn, activity_id)
        if row["status"] != "reserved":
            raise ApiError(409, "Only reserved activities can be rejected")
        db.execute(conn, f"UPDATE activities SET {CLEAR_RESERVATION}, remarks=%s WHERE activity_id=%s",
                   (remarks, activity_id))
        add_event(conn, activity_id, user["user_id"], "rejected", "success",
                  f"Rejected {row['student_name']}: {remarks}")
        row = load_activity(conn, activity_id)
    return 200, {"ok": True, "activity": activity_json(row, user)}


def h_revoke(req, user, body, query):
    activity_id = req_int(body, "activity_id")
    with db.connect() as conn:
        row = load_activity(conn, activity_id)
        if row["status"] != "approved":
            raise ApiError(409, "Only approved activities can be revoked")
        db.execute(conn, "UPDATE activities SET status='reserved', approved_by=NULL, approved_at=NULL "
                         "WHERE activity_id=%s", (activity_id,))
        add_event(conn, activity_id, user["user_id"], "revoked", "success", "Approval revoked")
        row = load_activity(conn, activity_id)
    return 200, {"ok": True, "activity": activity_json(row, user)}


def h_assign(req, user, body, query):
    activity_id = req_int(body, "activity_id")
    student_id = req_int(body, "student_id")
    org_id = req_int(body, "org_id", required=False)
    new_status = req_choice(body, "status", ("reserved", "approved"))
    with db.connect() as conn:
        row = load_activity(conn, activity_id)
        if as_date(row["activity_date"]) < today():
            raise ApiError(400, "This activity date has already passed")
        student = db.one_row(conn, "SELECT * FROM users WHERE user_id=%s AND role='student' AND is_active=1",
                             (student_id,))
        if not student:
            raise ApiError(400, "student_id is not an active student")
        org_id = org_id or student["org_id"]
        stamp = now()
        if new_status == "approved":
            db.execute(conn, "UPDATE activities SET status='approved', assigned_student_id=%s, org_id=%s, "
                             "proposal_version=GREATEST(proposal_version, 1), reserved_at=COALESCE(reserved_at, %s), "
                             "approved_by=%s, approved_at=%s WHERE activity_id=%s",
                       (student_id, org_id, stamp, user["user_id"], stamp, activity_id))
        else:
            db.execute(conn, "UPDATE activities SET status='reserved', assigned_student_id=%s, org_id=%s, "
                             "proposal_version=GREATEST(proposal_version, 1), reserved_at=COALESCE(reserved_at, %s), "
                             "approval_deadline=COALESCE(approval_deadline, %s), approved_by=NULL, approved_at=NULL "
                             "WHERE activity_id=%s",
                       (student_id, org_id, stamp, default_deadline(row["activity_date"]), activity_id))
        add_event(conn, activity_id, user["user_id"], "assigned", "success",
                  f"Assigned to {student['full_name']} as {new_status}")
        row = load_activity(conn, activity_id)
    return 200, {"ok": True, "activity": activity_json(row, user)}


def h_deadline(req, user, body, query):
    activity_id = req_int(body, "activity_id")
    deadline = req_date(body, "approval_deadline")
    with db.connect() as conn:
        row = load_activity(conn, activity_id)
        if row["status"] != "reserved":
            raise ApiError(409, "Approval deadlines apply to reserved activities only")
        db.execute(conn, "UPDATE activities SET approval_deadline=%s WHERE activity_id=%s", (deadline, activity_id))
        add_event(conn, activity_id, user["user_id"], "deadline_set", "success", f"Approval deadline {deadline}")
        row = load_activity(conn, activity_id)
    return 200, {"ok": True, "activity": activity_json(row, user)}


# --- Week 13 automation -----------------------------------------------------
def simulated_delivery(mode, attempt):
    """Stand-in for an email/SMS gateway. No real message is sent."""
    if mode == "normal":
        return True, "simulated notification recorded (not externally sent)"
    if mode == "transient":
        if attempt == 1:
            return False, "simulated dependency unavailable"
        return True, "simulated notification recorded after retry"
    return False, "simulated permanent delivery failure"


def h_automation_run(req, user, body, query):
    activity_id = req_int(body, "activity_id")
    mode = req_choice(body, "mode", ("normal", "transient", "permanent"))
    with db.connect() as conn:
        row = load_activity(conn, activity_id)
        if row["status"] != "reserved":
            raise ApiError(409, "Reminders run only for reserved activities awaiting approval")
        deadline = as_date(row["approval_deadline"])
        event_type = "overdue_escalation" if deadline and deadline < today() else "approval_reminder"
        attempts, delivered = 0, False
        for attempt in range(1, MAX_ATTEMPTS + 1):
            attempts = attempt
            delivered, detail = simulated_delivery(mode, attempt)
            add_event(conn, activity_id, user["user_id"], event_type,
                      "success" if delivered else "failed", detail, attempt)
            if delivered:
                break
            time.sleep(RETRY_BACKOFF * attempt)
        if not delivered:
            add_event(conn, activity_id, user["user_id"], "manual_review", "open",
                      f"max {MAX_ATTEMPTS} attempts reached; human follow-up needed", attempts)
    result = "success" if delivered else "manual_review"
    return 200, {"ok": True, "event_type": event_type, "attempts": attempts, "result": result,
                 "recovered": delivered and attempts > 1}


def h_release_expired(req, user, body, query):
    with db.connect() as conn:
        rows = db.all_rows(conn, "SELECT activity_id, title FROM activities "
                                 "WHERE status='reserved' AND activity_date < %s", (today(),))
        for r in rows:
            db.execute(conn, f"UPDATE activities SET {CLEAR_RESERVATION} WHERE activity_id=%s", (r["activity_id"],))
            add_event(conn, r["activity_id"], user["user_id"], "auto_released", "success",
                      "Unapproved reservation expired; slot released")
    return 200, {"ok": True, "released": len(rows)}


def h_events(req, user, body, query):
    raw_id = (query.get("activity_id") or [""])[0]
    where, params = [], []
    if raw_id:
        if not raw_id.isdigit():
            raise ApiError(400, "activity_id must be a positive integer")
        where.append("e.activity_id = %s")
        params.append(int(raw_id))
    if user["role"] == "student":
        where.append("a.assigned_student_id = %s")
        params.append(user["user_id"])
    sql = ("SELECT e.event_id, e.activity_id, a.title, e.event_type, e.attempt, e.status, e.detail, "
           "e.created_at, u.full_name AS actor FROM events e "
           "LEFT JOIN activities a ON a.activity_id = e.activity_id "
           "LEFT JOIN users u ON u.user_id = e.user_id" +
           (" WHERE " + " AND ".join(where) if where else "") +
           " ORDER BY e.event_id DESC LIMIT 200")
    with db.connect() as conn:
        rows = db.all_rows(conn, sql, tuple(params))
    for r in rows:
        r["created_at"] = fmt_dt(r["created_at"])
    return 200, {"ok": True, "events": rows}


def h_summary(req, user, body, query):
    with db.connect() as conn:
        counts = {s: 0 for s in STATUSES}
        for r in db.all_rows(conn, "SELECT status, COUNT(*) AS c FROM activities GROUP BY status"):
            counts[r["status"]] = int(r["c"])
        manual = db.one_row(conn, "SELECT COUNT(*) AS c FROM events WHERE event_type='manual_review'")["c"]
        overdue = db.one_row(conn, "SELECT COUNT(*) AS c FROM activities WHERE status='reserved' "
                                   "AND approval_deadline < %s", (today(),))["c"]
        payload = {"ok": True, "total": sum(counts.values()), **counts,
                   "manual_review": int(manual), "overdue": int(overdue)}
        if user["role"] == "student":
            mine = db.all_rows(conn, "SELECT status, COUNT(*) AS c FROM activities "
                                     "WHERE assigned_student_id=%s GROUP BY status", (user["user_id"],))
            payload["mine"] = {r["status"]: int(r["c"]) for r in mine}
    return 200, payload


# (method, path) -> (handler, required role: None = public, "any", "student", "admin")
ROUTES = {
    ("GET", "/health"): (h_health, None),
    ("POST", "/login"): (h_login, None),
    ("POST", "/logout"): (h_logout, "any"),
    ("GET", "/me"): (h_me, "any"),
    ("GET", "/organizations"): (h_organizations, "any"),
    ("GET", "/students"): (h_students, "admin"),
    ("GET", "/activities"): (h_list_activities, "any"),
    ("POST", "/activities"): (h_create_activity, "admin"),
    ("POST", "/reserve"): (h_reserve, "student"),
    ("POST", "/cancel"): (h_cancel, "student"),
    ("POST", "/revise"): (h_revise, "student"),
    ("POST", "/approve"): (h_approve, "admin"),
    ("POST", "/reject"): (h_reject, "admin"),
    ("POST", "/revoke"): (h_revoke, "admin"),
    ("POST", "/assign"): (h_assign, "admin"),
    ("POST", "/deadline"): (h_deadline, "admin"),
    ("POST", "/automation/run"): (h_automation_run, "admin"),
    ("POST", "/automation/release-expired"): (h_release_expired, "admin"),
    ("GET", "/events"): (h_events, "any"),
    ("GET", "/summary"): (h_summary, "any"),
}


# ---------------------------------------------------------------------------
# HTTP handler
# ---------------------------------------------------------------------------
def origin_allowed(origin):
    if not origin:
        return False
    parsed = urlparse(origin)
    return parsed.scheme in ("http", "https") and parsed.hostname in ALLOWED_ORIGIN_HOSTS


class Handler(BaseHTTPRequestHandler):
    server_version = "SOAAS/1.0"
    sys_version = ""

    # Week 15 H03: log the path only, never the query string, headers or body
    def log_message(self, fmt, *args):
        pass

    def log_request(self, code="-", size="-"):
        log.info('%s "%s %s" %s', self.client_address[0], self.command, urlparse(self.path).path, code)

    def cors_headers(self):
        origin = self.headers.get("Origin")
        if origin_allowed(origin):
            self.send_header("Access-Control-Allow-Origin", origin)
            self.send_header("Vary", "Origin")
            self.send_header("Access-Control-Allow-Headers", "Authorization, Content-Type")
            self.send_header("Access-Control-Allow-Methods", "GET, POST, OPTIONS")
            self.send_header("Access-Control-Max-Age", "600")

    def send_json(self, status, payload):
        data = json.dumps(payload, default=str).encode("utf-8")
        self.send_response(status)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(data)))
        self.send_header("Cache-Control", "no-store")
        self.send_header("X-Content-Type-Options", "nosniff")
        self.cors_headers()
        self.end_headers()
        self.wfile.write(data)

    def do_OPTIONS(self):
        if origin_allowed(self.headers.get("Origin")):
            self.send_response(204)
            self.cors_headers()
            self.send_header("Content-Length", "0")
            self.end_headers()
        else:
            self.send_json(403, {"ok": False, "error": "Origin not allowed"})

    def do_GET(self):
        self.dispatch("GET")

    def do_POST(self):
        self.dispatch("POST")

    def read_json(self):
        ctype = self.headers.get("Content-Type", "")
        if not ctype.lower().startswith("application/json"):
            raise ApiError(400, "Content-Type must be application/json")
        try:
            length = int(self.headers.get("Content-Length", "0"))
        except ValueError:
            raise ApiError(400, "Invalid Content-Length")
        if length > MAX_BODY_BYTES:
            raise ApiError(413, "Request body too large")
        raw = self.rfile.read(length) if length else b"{}"
        try:
            body = json.loads(raw.decode("utf-8"))
        except (ValueError, UnicodeDecodeError):
            raise ApiError(400, "Body must be valid JSON")
        if not isinstance(body, dict):
            raise ApiError(400, "Body must be a JSON object")
        return body

    def authenticate(self):
        header = self.headers.get("Authorization", "")
        if not header.startswith("Bearer ") or len(header) < 20:
            raise ApiError(401, "Authentication required")
        hashed = token_hash(header[7:].strip())
        with db.connect() as conn:
            row = db.one_row(conn,
                             "SELECT u.* FROM sessions s JOIN users u ON u.user_id = s.user_id "
                             "WHERE s.token_hash = %s AND s.revoked_at IS NULL AND s.expires_at > %s "
                             "AND u.is_active = 1", (hashed, now()))
        if not row:
            raise ApiError(401, "Invalid or expired session")
        row["_token_hash"] = hashed
        return row

    def serve_static(self, raw_path):
        """Serve the built Flutter Web app. Returns False when the file is not available."""
        if not os.path.isdir(WEB_DIR):
            return False
        rel = raw_path.lstrip("/") or "index.html"
        target = os.path.realpath(os.path.join(WEB_DIR, rel))
        if not (target == WEB_DIR or target.startswith(WEB_DIR + os.sep)):
            return False                                   # path traversal attempt
        if not os.path.isfile(target):
            if "." in os.path.basename(rel):
                return False                               # missing asset
            target = os.path.join(WEB_DIR, "index.html")   # single-page app fallback
        with open(target, "rb") as fh:
            data = fh.read()
        self.send_response(200)
        self.send_header("Content-Type", mimetypes.guess_type(target)[0] or "application/octet-stream")
        self.send_header("Content-Length", str(len(data)))
        self.send_header("X-Content-Type-Options", "nosniff")
        self.send_header("Cache-Control", "no-cache")
        self.end_headers()
        self.wfile.write(data)
        return True

    def dispatch(self, method):
        raw_path = urlparse(self.path).path
        path = raw_path.rstrip("/") or "/"
        query = parse_qs(urlparse(self.path).query)
        try:
            route = ROUTES.get((method, path))
            if not route and method == "GET" and "%" not in raw_path and ".." not in raw_path \
                    and self.serve_static(raw_path):
                return
            if not route:
                raise ApiError(404, "Not found")
            handler, role = route
            user = None
            if role:
                user = self.authenticate()
                if role != "any" and user["role"] != role:
                    raise ApiError(403, f"{role.capitalize()} role required")
            body = self.read_json() if method == "POST" else {}
            status, payload = handler(self, user, body, query)
        except ApiError as exc:
            status, payload = exc.status, {"ok": False, "error": exc.message}
        except Exception:
            log.exception("Unhandled error on %s %s", method, path)
            status, payload = 500, {"ok": False, "error": "Internal server error"}
        self.send_json(status, payload)


def make_server(host=HOST, port=PORT):
    server = ThreadingHTTPServer((host, port), Handler)
    server.daemon_threads = True
    if TLS_CERT and TLS_KEY:
        context = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
        context.minimum_version = ssl.TLSVersion.TLSv1_2
        context.load_cert_chain(TLS_CERT, TLS_KEY)
        server.socket = context.wrap_socket(server.socket, server_side=True)
    return server


if __name__ == "__main__":
    srv = make_server()
    scheme = "https" if TLS_CERT and TLS_KEY else "http"
    log.info("SOAAS API listening on %s://%s:%s (session %ss)", scheme, HOST, srv.server_address[1], SESSION_SECONDS)
    try:
        srv.serve_forever()
    except KeyboardInterrupt:
        log.info("Shutting down")
    finally:
        srv.server_close()
