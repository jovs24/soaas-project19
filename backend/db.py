"""MySQL access helpers for the SOAAS API.

Connection settings come from environment variables (see .env.example).
Every request opens one connection through `connect()`, which always
commits or rolls back and then closes it (Week 15 hardening H04).
"""
import contextlib
import os

import pymysql
import pymysql.cursors


def settings(database=None):
    return {
        "host": os.environ.get("SOAAS_DB_HOST", "127.0.0.1"),
        "port": int(os.environ.get("SOAAS_DB_PORT", "3306")),
        "user": os.environ.get("SOAAS_DB_USER", "root"),
        "password": os.environ.get("SOAAS_DB_PASSWORD", ""),
        "database": database if database is not None else os.environ.get("SOAAS_DB_NAME", "soaas_db"),
    }


@contextlib.contextmanager
def connect(database=None):
    cfg = settings(database)
    kwargs = dict(
        host=cfg["host"], port=cfg["port"], user=cfg["user"], password=cfg["password"],
        charset="utf8mb4", cursorclass=pymysql.cursors.DictCursor, autocommit=False,
        connect_timeout=5,
    )
    if cfg["database"]:
        kwargs["database"] = cfg["database"]
    conn = pymysql.connect(**kwargs)
    try:
        yield conn
        conn.commit()
    except Exception:
        conn.rollback()
        raise
    finally:
        conn.close()


def all_rows(conn, sql, params=()):
    with conn.cursor() as cur:
        cur.execute(sql, params)
        return list(cur.fetchall())


def one_row(conn, sql, params=()):
    with conn.cursor() as cur:
        cur.execute(sql, params)
        return cur.fetchone()


def execute(conn, sql, params=()):
    """Run INSERT/UPDATE/DELETE. Returns (rowcount, lastrowid)."""
    with conn.cursor() as cur:
        cur.execute(sql, params)
        return cur.rowcount, cur.lastrowid


def run_sql_file(conn, path):
    """Execute a .sql file statement by statement (used by tests and setup)."""
    with open(path, encoding="utf-8") as fh:
        text = "\n".join(line for line in fh if not line.strip().startswith("--"))
    for statement in text.split(";"):
        if statement.strip():
            execute(conn, statement)
