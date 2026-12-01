"""Show that passwords and session tokens are stored only as hashes (values truncated)."""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))), "backend"))
import local_env  # noqa: E402,F401
import db  # noqa: E402

with db.connect() as conn:
    print("users.password_hash (scrypt, truncated):")
    for r in db.all_rows(conn, "SELECT id_number, role, password_hash FROM users ORDER BY user_id"):
        print(f"  {r['id_number']:<10} {r['role']:<8} {r['password_hash'][:30]}...")
    print("\nsessions.token_hash (SHA-256 of bearer token, truncated):")
    for r in db.all_rows(conn, "SELECT session_id, user_id, token_hash, expires_at, revoked_at FROM sessions "
                               "ORDER BY session_id DESC LIMIT 5"):
        print(f"  #{r['session_id']:<4} user {r['user_id']}  {r['token_hash'][:16]}...  expires {r['expires_at']}  "
              f"revoked {r['revoked_at']}")
