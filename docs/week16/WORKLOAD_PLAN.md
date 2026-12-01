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

## Results table (fill in from your own runs)

| Metric | Ordinary | Peak | Protected |
|---|---|---|---|
| Requests | | | |
| Successful / failed | | | |
| Mean ms | | | |
| p50 ms | | | |
| p95 ms | | | |
| Throughput req/s | | | |

| Resource | Value |
|---|---|
| Backend PID | |
| Samples | |
| Average / peak CPU % | |
| Average / peak memory MB | |

Note: very low CPU readings at these rates are limited by sampling resolution and do not mean zero CPU use.
