"""Create soaas_db in the local XAMPP MySQL/MariaDB and load schema + sample data.
Also creates backend/.env.local with random demo passwords (never committed)
and seeds the demo accounts.

    python scripts/setup/setup_db.py
"""
import os
import secrets
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
BACKEND = os.path.join(ROOT, "backend")
sys.path.insert(0, BACKEND)
ENV_LOCAL = os.path.join(BACKEND, ".env.local")

if not os.path.exists(ENV_LOCAL):
    with open(ENV_LOCAL, "w", encoding="utf-8") as fh:
        fh.write("# Local test settings - excluded from Git. Do not share.\n")
        fh.write("SOAAS_DB_PASSWORD=\n")
        fh.write(f"SOAAS_ADMIN_PASSWORD=Adm-{secrets.token_urlsafe(9)}\n")
        fh.write(f"SOAAS_STUDENT_PASSWORD=Stu-{secrets.token_urlsafe(9)}\n")
    print("Created backend/.env.local with random demo passwords (not shown).")

import local_env  # noqa: E402,F401  (loads .env.local)
import db  # noqa: E402
import seed  # noqa: E402

with db.connect(database="") as conn:
    version = db.one_row(conn, "SELECT VERSION() AS v")["v"]
    db.execute(conn, "CREATE DATABASE IF NOT EXISTS soaas_db CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci")
print(f"Connected to MySQL/MariaDB {version}; database soaas_db ready.")

with db.connect() as conn:
    db.run_sql_file(conn, os.path.join(ROOT, "database", "schema.sql"))
    db.run_sql_file(conn, os.path.join(ROOT, "database", "sample_data.sql"))
    tables = [list(r.values())[0] for r in db.all_rows(conn, "SHOW TABLES")]
print("Tables:", ", ".join(tables))

seed.main()
