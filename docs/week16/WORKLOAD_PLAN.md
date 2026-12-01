# Week 16 — Workload Plan

| Profile | Endpoint | Clients | Rate per client | Duration | Expected requests |
|---|---|---|---|---|---|
| Ordinary | GET /health | 1 | 1 req/s | 60 s | 60 |
| Peak | GET /health | 5 | 1 req/s | 60 s | 300 |
| Protected | GET /summary (student token) | 1 | 1 req/s | 60 s | 60 |
| Protected peak (optional) | GET /activities (student token) | 5 | 1 req/s | 60 s | 300 |

Metrics: successful, failed, error %, mean, p50, p95, max latency (ms), throughput (req/s), CPU %, working-set memory (MB).

```powershell
python scripts\load_test.py --label ordinary --clients 1 --duration 60
python scripts\load_test.py --label peak --clients 5 --duration 60
python scripts\load_test.py --label protected --endpoint /summary --login STU-0001 --duration 60
# second window, during a run:
powershell -ExecutionPolicy Bypass -File scripts\resource_monitor.ps1 -Port 8091 -Seconds 60
python scripts\health_monitor.py --samples 10 --interval 2
```

Results append to `docs/week16/results.csv` and `docs/week16/resource_samples.csv`.

## Results table (measured 2026-12-02, branch week16-18-development, API on 127.0.0.1:8091)

| Metric | Ordinary (04:24) | Peak (04:22) | Protected (04:26) |
|---|---|---|---|
| Requests | 60 | 300 | 60 |
| Successful / failed | 60 / 0 | 300 / 0 | 60 / 0 |
| Mean ms | 28.757 | 37.125 | 37.498 |
| p50 ms | 28.078 | 16.73 | 35.051 |
| p95 ms | 37.299 | 40.494 | 62.07 |
| Max ms | 256.795 | 964.802 | 85.305 |
| Throughput req/s | 1.0 | 4.999 | 1.0 |

| Resource (during the peak run) | Value |
|---|---|
| Backend PID | 29300 (python) |
| Samples | 113 |
| Average / peak CPU % | 0.15 / 0.74 |
| Average / peak memory MB | 16.80 / 17.68 |

Observation: the peak run had one slow request (max 964.8 ms) while p95 stayed at 40.5 ms. Earlier (Week 14) each request to `localhost` took about 2 s because Windows tries IPv6 `::1` first while the API listens on IPv4 only; the load tests use `127.0.0.1` and are not affected.

Note: very low CPU readings at these rates are limited by sampling resolution and do not mean zero CPU use.
