# Campus App D26-M1, STEP 3C: authenticated read-only smoke tests.
# Designed for Windows PowerShell 5.1+. Does not call mutating attendance RPC.
# Run from project root: .\tool\d26_m1_stage3c_auth_readonly.ps1
$ErrorActionPreference = 'Stop'
$baseUrl = 'https://taqmosufhapstehgeonz.supabase.co'
$period = '2026-1'
$results = New-Object System.Collections.ArrayList
$key = $null

function Read-SecretText {
    param([string]$Prompt)
    $secure = Read-Host $Prompt -AsSecureString
    $ptr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($secure)
    try {
        return [Runtime.InteropServices.Marshal]::PtrToStringBSTR($ptr)
    }
    finally {
        [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($ptr)
        $secure = $null
    }
}

function Record-Result {
    param([string]$Label, [bool]$Passed, [string]$Detail)
    $status = if ($Passed) { 'PASS' } else { 'FAIL' }
    $color = if ($Passed) { 'Green' } else { 'Red' }
    Write-Host ("{0}: {1} ({2})" -f $Label,$status,$Detail) -ForegroundColor $color
    [void]$script:results.Add([PSCustomObject]@{ Check=$Label; Status=$status; Detail=$Detail })
}

function Start-DemoSession {
    param([string]$Identifier, [string]$Label)
    $password = Read-SecretText "Password $Label (input tersembunyi)"
    try {
        $loginBody = @{nim=$Identifier; password=$password} | ConvertTo-Json -Compress
        $login = Invoke-RestMethod -Uri "$script:baseUrl/functions/v1/login-with-nim" `
            -Method Post -Headers @{apikey=$script:key} -ContentType 'application/json' `
            -Body $loginBody -ErrorAction Stop
        if (-not $login.refresh_token) { throw 'Login tidak menghasilkan refresh token.' }
        $tokenBody = @{refresh_token=$login.refresh_token} | ConvertTo-Json -Compress
        $token = Invoke-RestMethod -Uri "$script:baseUrl/auth/v1/token?grant_type=refresh_token" `
            -Method Post -Headers @{apikey=$script:key} -ContentType 'application/json' `
            -Body $tokenBody -ErrorAction Stop
        if (-not $token.access_token) { throw 'Access token tidak tersedia.' }
        return @{ apikey=$script:key; Authorization="Bearer $($token.access_token)" }
    }
    finally {
        $password=$null; $loginBody=$null; $tokenBody=$null
        $login=$null; $token=$null
    }
}

function Call-Rpc {
    param([hashtable]$Headers, [string]$Rpc, [hashtable]$Body)
    $json = $Body | ConvertTo-Json -Depth 12 -Compress
    try {
        $data = Invoke-RestMethod -Uri "$script:baseUrl/rest/v1/rpc/$Rpc" -Method Post `
            -Headers $Headers -ContentType 'application/json' -Body $json -ErrorAction Stop
        return [PSCustomObject]@{ ok=$true; status=200; code=''; data=$data }
    }
    catch {
        $status = 0
        if ($null -ne $_.Exception.Response) {
            $status = [int]$_.Exception.Response.StatusCode
        }
        $message = [string]$_.ErrorDetails.Message
        $code = ''
        if ($message -match '"code"\s*:\s*"([^"]+)"') { $code = $Matches[1] }
        return [PSCustomObject]@{ ok=$false; status=$status; code=$code; data=$null }
    }
}

function Read-Attendance {
    param([hashtable]$Headers, [string]$Mode, [hashtable]$Filters, [int]$Limit=50)
    return Call-Rpc -Headers $Headers -Rpc 'd26_m1_attendance_read' -Body @{
        p_mode=$Mode; p_period=$script:period; p_filters=$Filters; p_cursor=$null; p_limit=$Limit
    }
}

function Read-Capabilities {
    param([hashtable]$Headers, [int]$Limit=50)
    return Call-Rpc -Headers $Headers -Rpc 'd26_m1_attendance_capabilities' -Body @{
        p_period=$script:period; p_cursor=$null; p_limit=$Limit
    }
}

function Is-Denied {
    param($Result)
    return (-not $Result.ok) -and ($Result.code -eq '42501')
}

try {
    if (-not (Test-Path '.\pubspec.yaml')) { throw 'Jalankan dari root campus_app.' }
    Write-Host '=== D26-M1 STEP 3C AUTH READ-ONLY ===' -ForegroundColor Cyan
    Write-Host 'Project: campus-app; Period: 2026-1; no write/seed/migration.'
    $key = Read-SecretText 'Supabase publishable key'
    if ([string]::IsNullOrWhiteSpace($key)) { throw 'Publishable key kosong.' }

    # BAP / Yanto: positive scoped summary, negative ownership, parameter guard.
    Write-Host "`n[1/4] BAP MONITORING" -ForegroundColor Cyan
    $bap = Start-DemoSession 'bap-demo-1' 'BAP Yanto'
    $cap = Read-Capabilities -Headers $bap
    $capOk = $cap.ok -and $null -ne $cap.data -and $cap.data.role -eq 'bap' `
       -and $cap.data.simulation -eq $true
    Record-Result 'BAP capability' $capOk ('HTTP {0}' -f $cap.status)
    $targets = @()
    if ($capOk) {
        $targets = @($cap.data.items | Where-Object { $_.kind -eq 'monitor_target' -and $_.student_id -and $_.offering_id })
    }
    Record-Result 'BAP assigned targets' ($targets.Count -gt 0) ('{0} authorized targets' -f $targets.Count)
    if ($targets.Count -gt 0) {
        $t=$targets[0]
        $summary=Read-Attendance -Headers $bap -Mode 'monitor_summary' -Filters @{
            student_id=[string]$t.student_id; offering_id=[string]$t.offering_id
        }
        $validSummary=$summary.ok -and $null -ne $summary.data -and `
            $summary.data.capacity -eq 'monitor' -and $null -ne $summary.data.data
        Record-Result 'BAP assigned summary' $validSummary ('HTTP {0}; summary may be empty' -f $summary.status)
        $wrong=Read-Attendance -Headers $bap -Mode 'monitor_summary' -Filters @{
            student_id='00000000-0000-0000-0000-000000000000'; offering_id=[string]$t.offering_id
        }
        Record-Result 'BAP unauthorized student denied' (Is-Denied $wrong) `
            ('HTTP {0}; code {1}' -f $wrong.status,$wrong.code)
        $detail=Read-Attendance -Headers $bap -Mode 'monitor_detail' -Filters @{
            student_id=[string]$t.student_id; offering_id=[string]$t.offering_id
        }
        Record-Result 'BAP detail requires session' `
            ((-not $detail.ok) -and $detail.code -eq '22023') `
            ('HTTP {0}; code {1}' -f $detail.status,$detail.code)
    }
    $forbidden=Read-Attendance -Headers $bap -Mode 'own_summary' -Filters @{}
    Record-Result 'BAP student-only mode denied' (Is-Denied $forbidden) `
        ('HTTP {0}; code {1}' -f $forbidden.status,$forbidden.code)
    $badLimit=Read-Capabilities -Headers $bap -Limit 0
    Record-Result 'BAP invalid limit rejected' `
        ((-not $badLimit.ok) -and $badLimit.code -eq '22023') `
        ('HTTP {0}; code {1}' -f $badLimit.status,$badLimit.code)
    $bap=$null

    # Student / Dante: own read, limit control and role denial.
    Write-Host "`n[2/4] STUDENT" -ForegroundColor Cyan
    $student=Start-DemoSession '20240801001' 'mahasiswa simulasi'
    $sc=Read-Capabilities -Headers $student
    Record-Result 'Student capability' ($sc.ok -and $sc.data.role -eq 'student') `
        ('HTTP {0}' -f $sc.status)
    $own=Read-Attendance -Headers $student -Mode 'own_summary' -Filters @{}
    Record-Result 'Student own summary' `
        ($own.ok -and $own.data.capacity -eq 'student' -and $null -ne $own.data.data) `
        ('HTTP {0}; empty attendance is allowed' -f $own.status)
    $history=Read-Attendance -Headers $student -Mode 'own_history' -Filters @{}
    Record-Result 'Student own history' ($history.ok -and $null -ne $history.data.data) `
        ('HTTP {0}' -f $history.status)
    $studentForbidden=Read-Attendance -Headers $student -Mode 'monitor_summary' -Filters @{}
    Record-Result 'Student BAP mode denied' (Is-Denied $studentForbidden) `
        ('HTTP {0}; code {1}' -f $studentForbidden.status,$studentForbidden.code)
    $student=$null

    # Instructor: only checks assigned worklist (does not create session).
    Write-Host "`n[3/4] INSTRUCTOR" -ForegroundColor Cyan
    $lecturer=Start-DemoSession '0314119001' 'dosen pengampu simulasi'
    $lc=Read-Capabilities -Headers $lecturer
    Record-Result 'Instructor capability' ($lc.ok -and $lc.data.role -eq 'lecturer') `
        ('HTTP {0}' -f $lc.status)
    $work=Read-Attendance -Headers $lecturer -Mode 'instructor_worklist' -Filters @{}
    Record-Result 'Instructor worklist' ($work.ok -and $null -ne $work.data.data) `
        ('HTTP {0}; zero eligible events may be valid' -f $work.status)
    $lecturerForbidden=Read-Attendance -Headers $lecturer -Mode 'own_summary' -Filters @{}
    Record-Result 'Instructor student mode denied' (Is-Denied $lecturerForbidden) `
        ('HTTP {0}; code {1}' -f $lecturerForbidden.status,$lecturerForbidden.code)
    $lecturer=$null

    # Advisor / Herman: positive advisee summary from server-scoped capability.
    Write-Host "`n[4/4] ADVISOR" -ForegroundColor Cyan
    $advisor=Start-DemoSession '0221028503' 'PA simulasi'
    $ac=Read-Capabilities -Headers $advisor
    Record-Result 'Advisor capability' ($ac.ok -and $ac.data.role -eq 'lecturer') `
        ('HTTP {0}' -f $ac.status)
    $advisees=@()
    if ($ac.ok) {
        $advisees=@($ac.data.items | Where-Object { $_.kind -eq 'advisee' -and $_.student_id })
    }
    Record-Result 'Advisor assigned targets' ($advisees.Count -gt 0) `
        ('{0} advisee(s)' -f $advisees.Count)
    if ($advisees.Count -gt 0) {
        $as=Read-Attendance -Headers $advisor -Mode 'advisor_summary' -Filters @{
            student_id=[string]$advisees[0].student_id
        }
        Record-Result 'Advisor assigned summary' `
            ($as.ok -and $as.data.capacity -eq 'advisor' -and $null -ne $as.data.data) `
            ('HTTP {0}' -f $as.status)
    }
    $advisorForbidden=Read-Attendance -Headers $advisor -Mode 'monitor_summary' -Filters @{}
    Record-Result 'Advisor BAP mode denied' (Is-Denied $advisorForbidden) `
        ('HTTP {0}; code {1}' -f $advisorForbidden.status,$advisorForbidden.code)
    $advisor=$null
}
catch {
    # Never echo raw HTTP responses, tokens or payloads. Report exception type only.
    Record-Result 'SETUP/AUTH' $false ($_.Exception.GetType().Name)
}
finally {
    $key=$null; $bap=$null; $student=$null; $lecturer=$null; $advisor=$null
    $cap=$null; $sc=$null; $lc=$null; $ac=$null
    Write-Host "`n=== STEP 3C READ-ONLY RESULTS ===" -ForegroundColor Cyan
    $results | Format-Table -AutoSize
    $fails=@($results | Where-Object { $_.Status -ne 'PASS' }).Count
    Write-Host ("Checks: {0}; failed: {1}" -f $results.Count,$fails)
    if ($fails -eq 0 -and $results.Count -ge 14) {
        Write-Host 'READ-ONLY AUTH CHECKS PASSED' -ForegroundColor Green
    }
    else {
        Write-Host 'READ-ONLY AUTH CHECKS INCOMPLETE OR FAILED' -ForegroundColor Yellow
    }
    Write-Host 'NOT VERIFIED: create/final/correct, two-connection races, audit delta, notices, final-session detail.' -ForegroundColor Yellow
    Write-Host 'No attendance mutation, seed, migration, commit or push performed.'
}
