"""
Week 14 - security smoke checks against the RUNNING local API.

    $env:SOAAS_ADMIN_PASSWORD   = "..."     # same values you used with seed.py
    $env:SOAAS_STUDENT_PASSWORD = "..."
    python test_security.py                 # default http://127.0.0.1:8091
    python test_security.py https://localhost:8091

Tokens and passwords are never printed.
"""
import json
import os
import ssl
import sys
import urllib.error
import urllib.request

import local_env  # noqa: F401  (reads demo passwords from backend/.env.local)

BASE = (sys.argv[1] if len(sys.argv) > 1 else os.environ.get("SOAAS_API", "http://127.0.0.1:8091")).rstrip("/")
ADMIN_ID, STUDENT_ID = "ADMIN-001", "STU-0001"
CTX = ssl.create_default_context()
results = []


def call(method, path, body=None, token=None):
    data = json.dumps(body).encode() if body is not None else None
    req = urllib.request.Request(BASE + path, data=data, method=method)
    if data is not None:
        req.add_header("Content-Type", "application/json")
    if token:
        req.add_header("Authorization", f"Bearer {token}")
    try:
        with urllib.request.urlopen(req, timeout=10, context=CTX if BASE.startswith("https") else None) as resp:
            return resp.status, json.loads(resp.read() or b"{}")
    except urllib.error.HTTPError as err:
        return err.code, json.loads(err.read() or b"{}")


def check(name, got, expected):
    ok = got == expected
    results.append(ok)
    print(f"{'PASS' if ok else 'FAIL'}: {name:<32} expected {expected}, got {got}")


def main():
    admin_pw = os.environ.get("SOAAS_ADMIN_PASSWORD")
    student_pw = os.environ.get("SOAAS_STUDENT_PASSWORD")
    if not admin_pw or not student_pw:
        sys.exit("Set SOAAS_ADMIN_PASSWORD and SOAAS_STUDENT_PASSWORD first.")

    print(f"Target: {BASE}")
    check("Health", call("GET", "/health")[0], 200)
    check("Missing token", call("GET", "/summary")[0], 401)
    check("Wrong password", call("POST", "/login", {"id_number": STUDENT_ID, "password": "not-the-password"})[0], 401)

    status, payload = call("POST", "/login", {"id_number": STUDENT_ID, "password": student_pw})
    check("Student login", status, 200)
    student = payload.get("token")
    status, payload = call("POST", "/login", {"id_number": ADMIN_ID, "password": admin_pw})
    check("Admin login", status, 200)
    admin = payload.get("token")

    check("Authenticated summary", call("GET", "/summary", token=student)[0], 200)
    check("Student denied admin action", call("POST", "/approve", {"activity_id": 1}, token=student)[0], 403)
    tampered = (student or "x")[:-3] + "abc"
    check("Tampered token", call("GET", "/summary", token=tampered)[0], 401)
    check("Admin token recognized", call("GET", "/students", token=admin)[0], 200)
    check("Logout", call("POST", "/logout", {}, token=student)[0], 200)
    check("Revoked token", call("GET", "/summary", token=student)[0], 401)
    call("POST", "/logout", {}, token=admin)

    passed = sum(results)
    print(f"\n{passed}/{len(results)} checks passed")
    sys.exit(0 if passed == len(results) else 1)


if __name__ == "__main__":
    main()
