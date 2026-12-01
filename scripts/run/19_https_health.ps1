# HTTPS health check with the mkcert certificate  (open this file, then Terminal > Run Active File)
# --ssl-no-revoke: Windows Schannel cannot check revocation for the local mkcert CA (it has no CRL/OCSP server).
# Chain and host-name verification still apply; an untrusted certificate would still fail.
Clear-Host
Write-Host "1) HTTPS with the trusted mkcert certificate:" -ForegroundColor Cyan
curl.exe -sS --ssl-no-revoke -w "`nHTTP %{http_code}  TLS verify result %{ssl_verify_result} (0 = trusted)`n" https://localhost:8091/health
Write-Host ""
Write-Host "2) Plain HTTP to the HTTPS port (expect failure, no data):" -ForegroundColor Cyan
curl.exe -sS -m 5 -w "`nHTTP %{http_code}`n" http://127.0.0.1:8091/health
Write-Host ""
Write-Host "3) HTTPS under a host name not on the certificate (expect TLS error):" -ForegroundColor Cyan
curl.exe -sS --ssl-no-revoke -m 5 -w "`nHTTP %{http_code}`n" --resolve soaas-wrong-name.test:8091:127.0.0.1 https://soaas-wrong-name.test:8091/health
