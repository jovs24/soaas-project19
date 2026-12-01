"""
Week 15 - repeatable API regression suite (MySQL).

Uses a SEPARATE database (default: soaas_test) that is dropped and rebuilt
on every run, plus an in-process server on a random localhost port.
Your real soaas_db data is never touched.

    cd backend
    python -m unittest -v test_api.py

Requires MySQL running and SOAAS_DB_USER / SOAAS_DB_PASSWORD with rights
to create the test database.
"""
import http.client
import json
import logging
import os
import secrets
import threading
import unittest
import uuid
from datetime import date, datetime, timedelta

TEST_DB = os.environ.get("SOAAS_TEST_DB_NAME", "soaas_test")
os.environ["SOAAS_DB_NAME"] = TEST_DB
os.environ["SOAAS_RETRY_BACKOFF"] = "0"
os.environ.pop("SOAAS_TLS_CERT", None)
os.environ.pop("SOAAS_TLS_KEY", None)

import local_env  # noqa: E402,F401
import db  # noqa: E402
import server  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PASSWORDS = {"ADMIN-T": secrets.token_urlsafe(12), "STU-A": secrets.token_urlsafe(12),
             "STU-B": secrets.token_urlsafe(12)}


class LogCapture(logging.Handler):
    def __init__(self):
        super().__init__()
        self.lines = []

    def emit(self, record):
        self.lines.append(record.getMessage())


class ApiTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        with db.connect(database="") as conn:
            db.execute(conn, f"CREATE DATABASE IF NOT EXISTS `{TEST_DB}` CHARACTER SET utf8mb4")
        with db.connect() as conn:
            db.run_sql_file(conn, os.path.join(ROOT, "database", "schema.sql"))
            db.run_sql_file(conn, os.path.join(ROOT, "database", "sample_data.sql"))
            jpcs = db.one_row(conn, "SELECT org_id FROM organizations WHERE acronym='JPCS'")["org_id"]
            for id_number, name, role in (("ADMIN-T", "Test Admin", "admin"),
                                          ("STU-A", "Test Student A", "student"),
                                          ("STU-B", "Test Student B", "student")):
                db.execute(conn, "INSERT INTO users (id_number, full_name, password_hash, role, org_id) "
                                 "VALUES (%s,%s,%s,%s,%s)",
                           (id_number, name, server.hash_password(PASSWORDS[id_number]), role,
                            None if role == "admin" else jpcs))
        cls.org_id = jpcs
        cls.capture = LogCapture()
        server.log.addHandler(cls.capture)
        for handler in server.log.handlers:   # keep the terminal readable: only warnings on screen
            if type(handler) is logging.StreamHandler:
                handler.setLevel(logging.WARNING)
        cls.httpd = server.make_server("127.0.0.1", 0)
        cls.port = cls.httpd.server_address[1]
        threading.Thread(target=cls.httpd.serve_forever, daemon=True).start()
        cls.admin = cls.login("ADMIN-T")
        cls.stu_a = cls.login("STU-A")
        cls.stu_b = cls.login("STU-B")

    @classmethod
    def tearDownClass(cls):
        cls.httpd.shutdown()
        cls.httpd.server_close()
        server.log.removeHandler(cls.capture)

    # ---- helpers ---------------------------------------------------------
    @classmethod
    def request(cls, method, path, body=None, token=None, headers=None, raw=None):
        conn = http.client.HTTPConnection("127.0.0.1", cls.port, timeout=10)
        hdrs = dict(headers or {})
        data = raw
        if body is not None:
            data = json.dumps(body).encode()
            hdrs.setdefault("Content-Type", "application/json")
        if token:
            hdrs["Authorization"] = f"Bearer {token}"
        conn.request(method, path, body=data, headers=hdrs)
        resp = conn.getresponse()
        text = resp.read().decode() or "{}"
        conn.close()
        try:
            payload = json.loads(text)
        except ValueError:
            payload = {}
        return resp.status, payload

    @classmethod
    def login(cls, id_number):
        status, payload = cls.request("POST", "/login", {"id_number": id_number, "password": PASSWORDS[id_number]})
        assert status == 200, payload
        return payload["token"]

    def new_activity(self, days_ahead=30, title=None):
        status, payload = self.request("POST", "/activities", {
            "title": title or "Test Slot", "venue": f"Room {uuid.uuid4().hex[:8]}",
            "activity_date": (date.today() + timedelta(days=days_ahead)).isoformat(),
            "start_time": "08:00", "end_time": "10:00"}, token=self.admin)
        self.assertEqual(status, 201, payload)
        return payload["activity"]["activity_id"]

    def reserve(self, activity_id, token=None):
        return self.request("POST", "/reserve", {"activity_id": activity_id, "org_id": self.org_id,
                                                 "purpose": "Org general assembly"}, token=token or self.stu_a)

    # ---- T01-T06 authentication / authorization --------------------------
    def test_T01_health(self):
        status, payload = self.request("GET", "/health")
        self.assertEqual(status, 200)
        self.assertTrue(payload["ok"])
        self.assertEqual(payload["database"], "up")

    def test_T02_missing_token(self):
        self.assertEqual(self.request("GET", "/summary")[0], 401)

    def test_T03_wrong_password(self):
        status, _ = self.request("POST", "/login", {"id_number": "STU-A", "password": "wrong-password"})
        self.assertEqual(status, 401)

    def test_T04_student_summary(self):
        status, payload = self.request("GET", "/summary", token=self.stu_a)
        self.assertEqual(status, 200)
        self.assertIn("available", payload)

    def test_T05_student_cannot_approve(self):
        activity_id = self.new_activity()
        self.reserve(activity_id)
        status, _ = self.request("POST", "/approve", {"activity_id": activity_id}, token=self.stu_a)
        self.assertEqual(status, 403)

    def test_T06_tampered_token(self):
        tampered = self.stu_a[:-2] + ("AA" if not self.stu_a.endswith("AA") else "BB")
        self.assertEqual(self.request("GET", "/summary", token=tampered)[0], 401)

    # ---- T07-T13 input validation and boundaries ------------------------
    def test_T07_empty_purpose(self):
        activity_id = self.new_activity()
        status, _ = self.request("POST", "/reserve", {"activity_id": activity_id, "org_id": self.org_id,
                                                      "purpose": "   "}, token=self.stu_a)
        self.assertEqual(status, 400)

    def test_T08_title_150_chars(self):
        self.new_activity(title="T" * 150)

    def test_T09_title_151_chars(self):
        status, _ = self.request("POST", "/activities", {
            "title": "T" * 151, "venue": "Hall", "activity_date": "2099-01-01",
            "start_time": "08:00", "end_time": "09:00"}, token=self.admin)
        self.assertEqual(status, 400)

    def test_T10_numeric_title(self):
        status, _ = self.request("POST", "/activities", {
            "title": 12345, "venue": "Hall", "activity_date": "2099-01-01",
            "start_time": "08:00", "end_time": "09:00"}, token=self.admin)
        self.assertEqual(status, 400)

    def test_T11_object_purpose(self):
        activity_id = self.new_activity()
        status, _ = self.request("POST", "/reserve", {"activity_id": activity_id, "org_id": self.org_id,
                                                      "purpose": {"x": 1}}, token=self.stu_a)
        self.assertEqual(status, 400)

    def test_T12_wrong_content_type(self):
        status, _ = self.request("POST", "/login", raw=b'{"id_number":"STU-A"}',
                                 headers={"Content-Type": "text/plain"})
        self.assertEqual(status, 400)

    def test_T13_invalid_date(self):
        status, _ = self.request("POST", "/activities", {
            "title": "Bad date", "venue": "Hall", "activity_date": "2026-13-45",
            "start_time": "08:00", "end_time": "09:00"}, token=self.admin)
        self.assertEqual(status, 400)

    # ---- T14-T18 core workflow: available -> reserved -> approved -------
    def test_T14_reserve_available(self):
        activity_id = self.new_activity()
        status, payload = self.reserve(activity_id)
        self.assertEqual(status, 200)
        self.assertEqual(payload["activity"]["status"], "reserved")
        self.assertEqual(payload["activity"]["assigned_student"], "Test Student A")

    def test_T15_double_booking_blocked(self):
        activity_id = self.new_activity()
        self.reserve(activity_id)
        status, _ = self.reserve(activity_id, token=self.stu_b)
        self.assertEqual(status, 409)

    def test_T16_cannot_cancel_others_reservation(self):
        activity_id = self.new_activity()
        self.reserve(activity_id)
        status, _ = self.request("POST", "/cancel", {"activity_id": activity_id}, token=self.stu_b)
        self.assertEqual(status, 403)

    def test_T17_revision_increments_version(self):
        activity_id = self.new_activity()
        self.reserve(activity_id)
        status, payload = self.request("POST", "/revise", {"activity_id": activity_id,
                                                           "purpose": "Updated program"}, token=self.stu_a)
        self.assertEqual(status, 200)
        self.assertEqual(payload["activity"]["proposal_version"], 2)

    def test_T18_admin_approves(self):
        activity_id = self.new_activity()
        self.reserve(activity_id)
        status, payload = self.request("POST", "/approve", {"activity_id": activity_id, "remarks": "OK"},
                                       token=self.admin)
        self.assertEqual(status, 200)
        self.assertEqual(payload["activity"]["status"], "approved")
        self.assertEqual(payload["activity"]["approved_by"], "Test Admin")

    # ---- T19-T22 Week 13 automation --------------------------------------
    def test_T19_transient_failure_recovers(self):
        activity_id = self.new_activity()
        self.reserve(activity_id)
        status, payload = self.request("POST", "/automation/run", {"activity_id": activity_id,
                                                                   "mode": "transient"}, token=self.admin)
        self.assertEqual(status, 200)
        self.assertEqual((payload["attempts"], payload["result"], payload["recovered"]), (2, "success", True))

    def test_T20_permanent_failure_manual_review(self):
        activity_id = self.new_activity()
        self.reserve(activity_id)
        status, payload = self.request("POST", "/automation/run", {"activity_id": activity_id,
                                                                   "mode": "permanent"}, token=self.admin)
        self.assertEqual(status, 200)
        self.assertEqual((payload["attempts"], payload["result"]), (3, "manual_review"))
        _, events = self.request("GET", f"/events?activity_id={activity_id}", token=self.admin)
        self.assertEqual(events["events"][0]["event_type"], "manual_review")

    def test_T21_overdue_escalation(self):
        activity_id = self.new_activity()
        self.reserve(activity_id)
        past = (date.today() - timedelta(days=3)).isoformat()
        self.assertEqual(self.request("POST", "/deadline", {"activity_id": activity_id, "approval_deadline": past},
                                      token=self.admin)[0], 200)
        _, payload = self.request("POST", "/automation/run", {"activity_id": activity_id, "mode": "normal"},
                                  token=self.admin)
        self.assertEqual(payload["event_type"], "overdue_escalation")

    def test_T22_reject_returns_to_available(self):
        activity_id = self.new_activity()
        self.reserve(activity_id)
        status, payload = self.request("POST", "/reject", {"activity_id": activity_id, "remarks": "Venue closed"},
                                       token=self.admin)
        self.assertEqual(status, 200)
        self.assertEqual(payload["activity"]["status"], "available")
        self.assertIsNone(payload["activity"]["assigned_student_id"])

    # ---- T23-T28 hardening / sessions -------------------------------------
    def test_T23_string_activity_id(self):
        status, _ = self.request("POST", "/reserve", {"activity_id": "1", "org_id": self.org_id,
                                                      "purpose": "x"}, token=self.stu_a)
        self.assertEqual(status, 400)

    def test_T24_logout_revokes_token(self):
        token = self.login("STU-B")
        self.assertEqual(self.request("POST", "/logout", {}, token=token)[0], 200)
        self.assertEqual(self.request("GET", "/summary", token=token)[0], 401)

    def test_T25_expired_session_rejected(self):
        token = secrets.token_urlsafe(32)
        past = datetime.now() - timedelta(hours=1)
        with db.connect() as conn:
            uid = db.one_row(conn, "SELECT user_id FROM users WHERE id_number='STU-A'")["user_id"]
            db.execute(conn, "INSERT INTO sessions (token_hash, user_id, created_at, expires_at) VALUES (%s,%s,%s,%s)",
                       (server.token_hash(token), uid, past, past + timedelta(minutes=15)))
        self.assertEqual(self.request("GET", "/summary", token=token)[0], 401)

    def test_T26_query_string_not_logged(self):
        marker = "PRIVATE_MARKER_" + uuid.uuid4().hex
        self.request("GET", f"/health?note={marker}")
        self.assertFalse(any(marker in line for line in self.capture.lines))

    def test_T27_cors_preflight(self):
        ok, _ = self.request("OPTIONS", "/login", headers={"Origin": "http://localhost:5000",
                                                           "Access-Control-Request-Method": "POST"})
        bad, _ = self.request("OPTIONS", "/login", headers={"Origin": "http://evil.example",
                                                            "Access-Control-Request-Method": "POST"})
        self.assertEqual((ok, bad), (204, 403))

    def test_T28_venue_conflict(self):
        venue = f"Room {uuid.uuid4().hex[:8]}"
        body = {"title": "First", "venue": venue, "activity_date": "2099-02-01",
                "start_time": "08:00", "end_time": "12:00"}
        self.assertEqual(self.request("POST", "/activities", body, token=self.admin)[0], 201)
        body.update(title="Overlap", start_time="11:00", end_time="13:00")
        self.assertEqual(self.request("POST", "/activities", body, token=self.admin)[0], 409)

    def test_T29_admin_assigns_student(self):
        activity_id = self.new_activity()
        _, students = self.request("GET", "/students", token=self.admin)
        stu_b = next(s for s in students["students"] if s["id_number"] == "STU-B")
        status, payload = self.request("POST", "/assign", {"activity_id": activity_id, "student_id": stu_b["user_id"],
                                                           "status": "approved"}, token=self.admin)
        self.assertEqual(status, 200)
        self.assertEqual((payload["activity"]["status"], payload["activity"]["assigned_student"]),
                         ("approved", "Test Student B"))

    def test_T30_student_cannot_see_others_purpose(self):
        activity_id = self.new_activity()
        self.reserve(activity_id)
        _, payload = self.request("GET", "/activities?status=reserved", token=self.stu_b)
        row = next(a for a in payload["activities"] if a["activity_id"] == activity_id)
        self.assertIsNone(row["purpose"])
        self.assertEqual(row["assigned_student"], "Test Student A")

    def test_T31_path_traversal_blocked(self):
        for path in ("/../backend/.env.local", "/%2e%2e/backend/.env.local", "/..%2fbackend%2f.env.local"):
            status, _ = self.request("GET", path)
            self.assertEqual(status, 404, path)


if __name__ == "__main__":
    unittest.main(verbosity=2)
