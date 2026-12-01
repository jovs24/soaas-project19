# Logs in as the demo student and calls the admin-only /approve route.
# Prints only HTTP status codes; the token and password are never printed.
$envFile = Join-Path $PSScriptRoot "..\..\backend\.env.local"
$pw = (Get-Content $envFile | Where-Object { $_ -like "SOAAS_STUDENT_PASSWORD=*" }) -replace "^SOAAS_STUDENT_PASSWORD=", ""
$body = @{ id_number = "STU-0001"; password = $pw } | ConvertTo-Json
$login = Invoke-RestMethod -Method Post -Uri http://127.0.0.1:8091/login -ContentType "application/json" -Body $body
Write-Host "Student login: OK (signed in as $($login.user.full_name), role $($login.user.role))"
try {
    Invoke-RestMethod -Method Post -Uri http://127.0.0.1:8091/approve -ContentType "application/json" `
        -Headers @{ Authorization = "Bearer $($login.token)" } -Body '{"activity_id":1}' | Out-Null
    Write-Host "POST /approve as student -> 200 (UNEXPECTED)"
} catch {
    $code = $_.Exception.Response.StatusCode.value__
    $msg = ($_.ErrorDetails.Message | ConvertFrom-Json).error
    Write-Host "POST /approve as student -> HTTP $code  ($msg)"
}
Invoke-RestMethod -Method Post -Uri http://127.0.0.1:8091/logout -ContentType "application/json" `
    -Headers @{ Authorization = "Bearer $($login.token)" } -Body '{}' | Out-Null
