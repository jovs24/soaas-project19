"""
Week 15 - static source checks for the hardening controls.
Searches the backend source for each control and prints True/False.
This confirms the code is present; behaviour is tested by test_api.py.

    python scripts/hardening_check.py
"""
import os
import re

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
server = open(os.path.join(ROOT, "backend", "server.py"), encoding="utf-8").read()
dbsrc = open(os.path.join(ROOT, "backend", "db.py"), encoding="utf-8").read()

checks = {
    "DB connection closed in finally block": "finally:" in dbsrc and "conn.close()" in dbsrc,
    "JSON Content-Type required": "Content-Type must be application/json" in server,
    "Request size limit (413)": "MAX_BODY_BYTES" in server and "413" in server,
    "Path-only request logging": "urlparse(self.path).path" in server and "def log_message" in server,
    "Server-side role authorization": 'raise ApiError(403' in server,
    "Passwords hashed with scrypt": "hashlib.scrypt" in server,
    "Only token hashes stored": "token_hash(token)" in server,
    "Parameterised SQL (%s placeholders)": len(re.findall(r"%s", server)) > 20 and "f\"SELECT" not in server,
}
for name, ok in checks.items():
    print(f"{name:<40} {ok}")
print(f"\n{sum(checks.values())}/{len(checks)} checks True")
