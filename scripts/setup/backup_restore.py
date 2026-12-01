"""Week 16 - MySQL backup and restore rehearsal using XAMPP's mysqldump/mysql.
Restores into a SEPARATE database (soaas_restore_check) and compares row counts.

    python scripts/setup/backup_restore.py
"""
import os
import subprocess
import sys
from datetime import datetime

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.join(ROOT, "backend"))
import local_env  # noqa: E402,F401
import db  # noqa: E402

BIN = os.environ.get("SOAAS_MYSQL_BIN", r"C:\xampp\mysql\bin")
USER = os.environ.get("SOAAS_DB_USER", "root")
PW = os.environ.get("SOAAS_DB_PASSWORD", "")
auth = ["-u", USER] + ([f"-p{PW}"] if PW else [])
backups = os.path.join(ROOT, "backups")
os.makedirs(backups, exist_ok=True)
dump = os.path.join(backups, f"soaas_{datetime.now():%Y%m%d_%H%M%S}.sql")

print(f"1) Backing up soaas_db -> {os.path.relpath(dump, ROOT)}")
with open(dump, "wb") as fh:
    subprocess.run([os.path.join(BIN, "mysqldump.exe"), *auth, "--single-transaction", "soaas_db"], stdout=fh, check=True)
print(f"   size: {os.path.getsize(dump) / 1024:.1f} KB")

print("2) Restoring into separate database soaas_restore_check")
with db.connect(database="") as conn:
    db.execute(conn, "DROP DATABASE IF EXISTS soaas_restore_check")
    db.execute(conn, "CREATE DATABASE soaas_restore_check CHARACTER SET utf8mb4")
with open(dump, "rb") as fh:
    subprocess.run([os.path.join(BIN, "mysql.exe"), *auth, "soaas_restore_check"], stdin=fh, check=True)

print("3) Comparing row counts (live vs restored)")
ok = True
for table in ("organizations", "users", "activities", "events", "sessions"):
    with db.connect(database="soaas_db") as conn:
        live = db.one_row(conn, f"SELECT COUNT(*) AS c FROM {table}")["c"]
    with db.connect(database="soaas_restore_check") as conn:
        restored = db.one_row(conn, f"SELECT COUNT(*) AS c FROM {table}")["c"]
    ok &= live == restored
    print(f"   {table:<14} live {live:>4}   restored {restored:>4}   {'MATCH' if live == restored else 'DIFF'}")
print("RESULT:", "restore verified" if ok else "counts differ (activity during backup?)")
with db.connect(database="") as conn:
    db.execute(conn, "DROP DATABASE soaas_restore_check")
print("Cleanup: soaas_restore_check dropped; live soaas_db was not modified.")
