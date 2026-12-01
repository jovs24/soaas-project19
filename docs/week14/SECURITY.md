# Week 14 — Secure Data Exchange and Encryption (SA8 + IA5)

## Data-flow and protection matrix

| Flow / asset | Protection | How to evidence |
|---|---|---|
| Login → API | Passwords hashed with **scrypt** (random salt) in MySQL; never in Flutter source | phpMyAdmin `users.password_hash`; `seed.py` reads passwords from env/prompt |
| Bearer token → protected routes | 256-bit random token; only its **SHA-256 hash** stored in `sessions`; 15-min expiry; revoked on logout | `test_security.py` (missing, tampered, revoked → 401) |
| Student → admin-only action | Role checked **on the server** for every route (403) | Student calling `/approve` → 403 |
| Student → another student's reservation | Ownership check on cancel/revise (403); others' purpose hidden | `test_api.py` T16, T30 |
| Browser → API | TLS 1.2+ with a trusted localhost certificate (mkcert) | `/health` shows `transport: https` |
| Input → MySQL | Parameterised queries only (no string-built SQL with user input); type/length validation | Blank/oversized/wrong-type input → 400 |
| Secrets → Git | `.gitignore` excludes `.env`, `*.pem`, `*.key`, `backups/`, logs | `git check-ignore -v backend/logs/server.log` |
| Request logs | Method + path + status only; no query strings, tokens or bodies | `backend/logs/server.log` |

## Local HTTPS with mkcert

```powershell
choco install mkcert          # or download mkcert.exe from GitHub releases
mkcert -install
mkdir C:\certs; cd C:\certs   # OUTSIDE the repository
mkcert localhost 127.0.0.1
$env:SOAAS_TLS_CERT = "C:\certs\localhost+1.pem"
$env:SOAAS_TLS_KEY  = "C:\certs\localhost+1-key.pem"
cd <repo>\backend; python server.py
# check: https://localhost:8091/health  → "transport": "https"
cd ..\flutter_web
flutter run -d chrome --dart-define=SOAAS_API_BASE=https://localhost:8091
```

## Session expiry test

```powershell
$env:SOAAS_SESSION_SECONDS = "10"; python server.py
# log in, wait 12 s, refresh → "Session expired. Please log in again."
# then restore: Remove-Item Env:SOAAS_SESSION_SECONDS
```

## Evidence capture steps (W14_E01 – W14_E13)

E01 Week 13 tag/branch kept · E02 `/health` · E03 login screen · E04 student signed in ("Data loaded (authorized session)") · E05 `/summary` without token → 401 · E06 student → `/approve` 403 · E07 tampered token 401 · E08 wrong password 401 (UI and script) · E09 logout + expired session 401 · E10 mkcert + HTTPS health + Flutter on HTTPS · E11 `git check-ignore` and `git status` (no secrets staged) · E12 invalid input 400 + log file shows path only · E13 `python test_security.py` result and GitHub push.

Quick manual checks in PowerShell:

```powershell
curl.exe -s -o NUL -w "%{http_code}`n" http://127.0.0.1:8091/summary          # 401
$body = '{"id_number":"STU-0001","password":"wrong-pass"}'
curl.exe -s -w "`n%{http_code}`n" -H "Content-Type: application/json" -d $body http://127.0.0.1:8091/login   # 401
```

## Residual risks

Demo accounts only; no MFA, lockout or rate limiting. HTTPS tested on localhost only. Tokens live in browser memory and are lost on page reload (by design). No external penetration test.
