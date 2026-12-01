# Sends invalid reservation input as the demo student and prints the HTTP status and message.
$envFile = Join-Path $PSScriptRoot "..\..\backend\.env.local"
$pw = (Get-Content $envFile | Where-Object { $_ -like "SOAAS_STUDENT_PASSWORD=*" }) -replace "^SOAAS_STUDENT_PASSWORD=", ""
$login = Invoke-RestMethod -Method Post -Uri http://127.0.0.1:8091/login -ContentType "application/json" `
    -Body (@{ id_number = "STU-0001"; password = $pw } | ConvertTo-Json)
$h = @{ Authorization = "Bearer $($login.token)" }
$cases = @(
    @{ name = "Blank purpose";          body = '{"activity_id":5,"org_id":1,"purpose":"   "}' },
    @{ name = "activity_id as text";    body = '{"activity_id":"5","org_id":1,"purpose":"Assembly"}' },
    @{ name = "Purpose over 500 chars"; body = (@{ activity_id = 5; org_id = 1; purpose = ("x" * 501) } | ConvertTo-Json) }
)
foreach ($c in $cases) {
    try {
        Invoke-RestMethod -Method Post -Uri http://127.0.0.1:8091/reserve -ContentType "application/json" -Headers $h -Body $c.body | Out-Null
        Write-Host ("{0,-24} -> 200 (UNEXPECTED)" -f $c.name)
    } catch {
        $code = $_.Exception.Response.StatusCode.value__
        $msg = ($_.ErrorDetails.Message | ConvertFrom-Json).error
        Write-Host ("{0,-24} -> HTTP {1}  {2}" -f $c.name, $code, $msg)
    }
}
$s = Invoke-RestMethod -Uri "http://127.0.0.1:8091/activities?status=reserved" -Headers $h
Write-Host "Activity #5 still available: $((Invoke-RestMethod -Uri 'http://127.0.0.1:8091/activities?status=available' -Headers $h).activities.activity_id -contains 5)"
Invoke-RestMethod -Method Post -Uri http://127.0.0.1:8091/logout -ContentType "application/json" -Headers $h -Body '{}' | Out-Null
