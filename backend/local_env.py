"""Load local, untracked settings from backend/.env.local into the environment.

The file holds KEY=VALUE lines (DB password, demo account passwords) and is
excluded from Git. Real environment variables always take priority.
"""
import os

PATH = os.path.join(os.path.dirname(os.path.abspath(__file__)), ".env.local")


def load():
    if not os.path.exists(PATH):
        return
    with open(PATH, encoding="utf-8") as fh:
        for line in fh:
            line = line.strip()
            if line and not line.startswith("#") and "=" in line:
                key, value = line.split("=", 1)
                os.environ.setdefault(key.strip(), value.strip())


load()
