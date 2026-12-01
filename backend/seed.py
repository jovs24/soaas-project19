"""Create the demo admin and student accounts.

Passwords are never stored in source code. Provide them through
environment variables or type them when prompted:

    SOAAS_ADMIN_PASSWORD     password for ADMIN-001
    SOAAS_STUDENT_PASSWORD   password shared by the demo students

Usage:  python seed.py            (run once after importing schema.sql + sample_data.sql)
"""
import getpass
import os

import local_env  # noqa: F401
import db
from server import hash_password

DEMO_USERS = [
    # id_number, full_name, role, course, year_level, org acronym
    ("ADMIN-001", "Demo OSA Admin", "admin", None, None, None),
    ("STU-0001", "Demo Student A", "student", "BSIT", 3, "JPCS"),
    ("STU-0002", "Demo Student B", "student", "BSCS", 3, "SSC"),
    ("STU-0003", "Demo Student C", "student", "BSIT", 2, "ACS"),
]


def ask(env_name, label):
    value = os.environ.get(env_name)
    while not value or len(value) < 8:
        value = getpass.getpass(f"{label} (min 8 characters): ")
    return value


def main():
    admin_pw = ask("SOAAS_ADMIN_PASSWORD", "Admin password")
    student_pw = ask("SOAAS_STUDENT_PASSWORD", "Student password")
    with db.connect() as conn:
        for id_number, name, role, course, year, acronym in DEMO_USERS:
            org = db.one_row(conn, "SELECT org_id FROM organizations WHERE acronym=%s", (acronym,)) if acronym else None
            pw_hash = hash_password(admin_pw if role == "admin" else student_pw)
            exists = db.one_row(conn, "SELECT user_id FROM users WHERE id_number=%s", (id_number,))
            if exists:
                db.execute(conn, "UPDATE users SET password_hash=%s WHERE user_id=%s", (pw_hash, exists["user_id"]))
                print(f"updated  {id_number:10} {name}")
            else:
                db.execute(conn, "INSERT INTO users (id_number, full_name, password_hash, role, course, year_level, org_id) "
                                 "VALUES (%s,%s,%s,%s,%s,%s,%s)",
                           (id_number, name, pw_hash, role, course, year, org["org_id"] if org else None))
                print(f"created  {id_number:10} {name}")
    print("Done. Passwords were not printed; they stay in your environment or the untracked backend/.env.local.")


if __name__ == "__main__":
    main()
