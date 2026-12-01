"""
Week 16 - fixed-rate workload test (standard library only).

Ordinary:  python scripts/load_test.py --rate 1 --clients 1 --duration 60
Peak:      python scripts/load_test.py --rate 1 --clients 5 --duration 60
Protected: python scripts/load_test.py --endpoint /summary --login STU-0001 --clients 1 --duration 60
           (reads the password from SOAAS_STUDENT_PASSWORD; never printed)

Each client sends `rate` requests per second. Results are appended to
docs/week16/results.csv so ordinary and peak runs can be compared.
"""
import argparse
import csv
import json
import os
import statistics
import threading
import time
import urllib.error
import urllib.request
from datetime import datetime

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
import sys  # noqa: E402
sys.path.insert(0, os.path.join(ROOT, "backend"))
import local_env  # noqa: E402,F401


def login(base, id_number):
    password = os.environ.get("SOAAS_ADMIN_PASSWORD" if id_number.startswith("ADMIN") else "SOAAS_STUDENT_PASSWORD")
    if not password:
        raise SystemExit("Set SOAAS_STUDENT_PASSWORD / SOAAS_ADMIN_PASSWORD for protected tests.")
    req = urllib.request.Request(base + "/login", method="POST",
                                 data=json.dumps({"id_number": id_number, "password": password}).encode(),
                                 headers={"Content-Type": "application/json"})
    with urllib.request.urlopen(req, timeout=10) as resp:
        return json.loads(resp.read())["token"]


def worker(base, endpoint, token, rate, duration, latencies, errors, lock):
    interval = 1.0 / rate
    end = time.perf_counter() + duration
    next_send = time.perf_counter()
    while next_send < end:
        req = urllib.request.Request(base + endpoint)
        if token:
            req.add_header("Authorization", f"Bearer {token}")
        start = time.perf_counter()
        try:
            with urllib.request.urlopen(req, timeout=10) as resp:
                resp.read()
                ok = resp.status == 200
        except (urllib.error.URLError, OSError):
            ok = False
        elapsed = (time.perf_counter() - start) * 1000
        with lock:
            (latencies if ok else errors).append(elapsed)
        next_send += interval
        time.sleep(max(0.0, next_send - time.perf_counter()))


def percentile(values, pct):
    ordered = sorted(values)
    if not ordered:
        return 0.0
    k = (len(ordered) - 1) * pct / 100
    lo, hi = int(k), min(int(k) + 1, len(ordered) - 1)
    return ordered[lo] + (ordered[hi] - ordered[lo]) * (k - lo)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--base", default=os.environ.get("SOAAS_API", "http://127.0.0.1:8091"))
    ap.add_argument("--endpoint", default="/health")
    ap.add_argument("--rate", type=float, default=1.0, help="requests per second per client")
    ap.add_argument("--clients", type=int, default=1)
    ap.add_argument("--duration", type=int, default=60)
    ap.add_argument("--login", help="ID number to log in as for protected endpoints")
    ap.add_argument("--label", default="")
    args = ap.parse_args()
    base = args.base.rstrip("/")
    token = login(base, args.login) if args.login else None

    latencies, errors, lock = [], [], threading.Lock()
    threads = [threading.Thread(target=worker, args=(base, args.endpoint, token, args.rate, args.duration,
                                                     latencies, errors, lock)) for _ in range(args.clients)]
    started = time.perf_counter()
    for t in threads:
        t.start()
    for t in threads:
        t.join()
    wall = time.perf_counter() - started
    total = len(latencies) + len(errors)
    row = {
        "timestamp": datetime.now().isoformat(timespec="seconds"),
        "label": args.label or f"{args.endpoint} x{args.clients}",
        "endpoint": args.endpoint, "clients": args.clients, "rate_per_client": args.rate,
        "duration_s": args.duration, "requests": total, "successful": len(latencies), "failed": len(errors),
        "error_pct": round(100 * len(errors) / total, 2) if total else 0,
        "mean_ms": round(statistics.mean(latencies), 3) if latencies else 0,
        "p50_ms": round(percentile(latencies, 50), 3), "p95_ms": round(percentile(latencies, 95), 3),
        "max_ms": round(max(latencies), 3) if latencies else 0,
        "throughput_rps": round(len(latencies) / wall, 3) if wall else 0,
    }
    for key, value in row.items():
        print(f"{key:>16}: {value}")
    out = os.path.join(ROOT, "docs", "week16", "results.csv")
    new_file = not os.path.exists(out)
    with open(out, "a", newline="", encoding="utf-8") as fh:
        writer = csv.DictWriter(fh, fieldnames=list(row))
        if new_file:
            writer.writeheader()
        writer.writerow(row)
    print(f"\nAppended to {os.path.relpath(out, ROOT)}")
    if token:
        try:
            urllib.request.urlopen(urllib.request.Request(base + "/logout", method="POST", data=b"{}",
                                   headers={"Content-Type": "application/json", "Authorization": f"Bearer {token}"}))
        except urllib.error.URLError:
            pass


if __name__ == "__main__":
    main()
