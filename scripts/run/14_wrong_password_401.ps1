# Wrong password (expect 401)  (open this file, then Terminal > Run Active File)
Clear-Host
$body = @{ id_number = "STU-0001"; password = "wrong-password" } | ConvertTo-Json
try {
    Invoke-RestMethod -Method Post -Uri http://127.0.0.1:8091/login -ContentType "application/json" -Body $body | Out-Null
    Write-Host "POST /login with wrong password -> 200 (UNEXPECTED)"
} catch {
    Write-Host ("POST /login with wrong password -> HTTP " + $_.Exception.Response.StatusCode.value__ + "  " + $_.ErrorDetails.Message)
}
