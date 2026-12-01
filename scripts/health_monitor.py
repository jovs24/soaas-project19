"""
Week 16 - periodic health monitoring.

    python scripts/health_monitor.py --samples 10 --interval 2
"""
import argparse
import json
import os
import time
import urllib.error
import urllib.request
from datetime import datetime


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--base", default=os.environ.get("SOAAS_API", "http://127.0.0.1:8091"))
    ap.add_argument("--samples", type=int, default=10)
    ap.add_argument("--interval", type=float, default=2.0)
    args = ap.parse_args()
    healthy = 0
    for i in range(1, args.samples + 1):
        start = time.perf_counter()
        try:
            with urllib.request.urlopen(args.base.rstrip("/") + "/health", timeout=5) as resp:
                body = json.loads(resp.read())
                ok = resp.status == 200 and body.get("ok")
                note = f"HTTP {resp.status} database={body.get('database')}"
        except urllib.error.HTTPError as err:
            ok, note = False, f"HTTP {err.code}"
        except (urllib.error.URLError, OSError) as err:
            ok, note = False, f"HTTP 000 ({type(err).__name__})"
        ms = (time.perf_counter() - start) * 1000
        healthy += bool(ok)
        print(f"{datetime.now():%H:%M:%S}  sample {i:>2}/{args.samples}  {'HEALTHY' if ok else 'FAILED '}  "
              f"{ms:7.2f} ms  {note}")
        if i < args.samples:
            time.sleep(args.interval)
    print(f"\nHealthy: {healthy}/{args.samples}   Failed: {args.samples - healthy}")


if __name__ == "__main__":
    main()
