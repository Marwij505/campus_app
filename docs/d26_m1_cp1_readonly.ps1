# CP1 evidence collection only. No tests/builds, network, writes or secret reads.
# User or authorized agent may run selected checks. Evidence is not automatic approval.
param(
    [ValidateSet('V01','V02','V07','V08')]
    [string[]]$Checks = @('V01','V02','V07','V08')
)
$ErrorActionPreference = 'Stop'
$cp1Root = Split-Path -Parent $PSScriptRoot
function Read-Cp1Git {
    param([string[]]$Arguments)
    $result = & git --no-optional-locks -C $cp1Root @Arguments
    if ($LASTEXITCODE -ne 0) { throw 'Git inspection failed; do not classify the check as PASS.' }
    return $result
}
function Write-Cp1Evidence {
    param([string]$Id, [object]$Evidence)
    [pscustomobject]@{ id=$Id; evidence=$Evidence; status='AWAITING_REVIEW' } |
        ConvertTo-Json -Depth 8
}
$cp1Srs = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'd26_m1_srs.md') -Raw -Encoding UTF8
$cp1Decision = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'd26_m1_decisions.md') -Raw -Encoding UTF8
$cp1Verify = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'd26_m1_verification.md') -Raw -Encoding UTF8
if ($Checks -contains 'V01') {
$cp1HashRows = @([regex]::Matches($cp1Decision, '(?m)^\| ([^|]+) \| ([a-f0-9]{64}) \|\s*$'))
$cp1HashProblems = @()
$cp1ExcludedManifestPaths = @()
$cp1Compared = 0
foreach ($row in $cp1HashRows) {
    $relative = $row.Groups[1].Value.Trim()
    # The recorded progress hash precedes authorized CP1 documentation edits.
    if ($relative -eq 'project_progress.md') {
        $cp1ExcludedManifestPaths += $relative
        continue
    }
    $full = Join-Path $cp1Root $relative
    if (-not (Test-Path -LiteralPath $full -PathType Leaf)) {
        $cp1HashProblems += "MISSING: $relative"
        continue
    }
    $actual = (Get-FileHash -LiteralPath $full -Algorithm SHA256).Hash.ToLowerInvariant()
    $cp1Compared++
    if ($actual -ne $row.Groups[2].Value) { $cp1HashProblems += "CHANGED: $relative" }
}
Write-Cp1Evidence 'V01' @{
    checked_at=[DateTimeOffset]::Now.ToString('o')
    branch=(Read-Cp1Git -Arguments @('branch','--show-current'))
    head=(Read-Cp1Git -Arguments @('rev-parse','HEAD'))
    status=@(Read-Cp1Git -Arguments @('status','--short','--untracked-files=all'))
    manifest_rows=$cp1HashRows.Count
    excluded_manifest_paths=$cp1ExcludedManifestPaths
    compared=$cp1Compared
    hash_problems=$cp1HashProblems
}
}
if ($Checks -contains 'V02') {
$cp1Kinds = @(
    @{ Name='FR'; Pattern='(?m)^\| (D26-M1-FR-\d{3}) \u2014'; Count=22; Prefix='D26-M1-FR-'; Digits=3 },
    @{ Name='NFR'; Pattern='(?m)^\| (D26-M1-NFR-\d{3}) \u2014'; Count=9; Prefix='D26-M1-NFR-'; Digits=3 },
    @{ Name='AC'; Pattern='(D26-M1-AC-\d{3}):'; Count=31; Prefix='D26-M1-AC-'; Digits=3 },
    @{ Name='BR'; Pattern='(?m)^\| (BR-\d{2}) '; Count=14; Prefix='BR-'; Digits=2 }
)
$cp1IdReport = @()
foreach ($kind in $cp1Kinds) {
    $actualIds = @([regex]::Matches($cp1Srs,$kind.Pattern) | ForEach-Object { $_.Groups[1].Value })
    $expectedIds = @(1..$kind.Count | ForEach-Object { $kind.Prefix + $_.ToString('D' + $kind.Digits) })
    $cp1IdReport += [pscustomobject]@{
        kind=$kind.Name; rows=$actualIds.Count
        missing=@($expectedIds | Where-Object { $_ -notin $actualIds })
        unexpected=@($actualIds | Where-Object { $_ -notin $expectedIds })
        duplicates=@($actualIds | Group-Object | Where-Object Count -gt 1 | Select-Object -ExpandProperty Name)
    }
}
$cp1RtmRows = @([regex]::Matches($cp1Verify,'(?m)^\| (D26-M1-(?:FR|NFR)-\d{3}) \|[^\r\n]*'))
$cp1RtmProblems = @()
$cp1ExpectedReqs = @((1..22 | ForEach-Object { 'D26-M1-FR-{0:D3}' -f $_ }) + (1..9 | ForEach-Object { 'D26-M1-NFR-{0:D3}' -f $_ }))
foreach ($req in $cp1ExpectedReqs) {
    $matching = @($cp1RtmRows | Where-Object { $_.Groups[1].Value -eq $req })
    $acNumber = [int]($req.Substring($req.Length-3))
    if ($req -like '*-NFR-*') { $acNumber += 22 }
    $acId = 'D26-M1-AC-{0:D3}' -f $acNumber
    if ($matching.Count -ne 1) { $cp1RtmProblems += "$req count=$($matching.Count)"; continue }
    $columns = $matching[0].Value.Split('|')
    if ($columns[3].Trim() -ne $acId -or $columns[4] -notmatch 'D26-M1-T\d{2}') {
        $cp1RtmProblems += "$req AC/test mapping differs"
    }
}
Write-Cp1Evidence 'V02' @{ ids=$cp1IdReport; rtm_rows=$cp1RtmRows.Count; rtm_problems=$cp1RtmProblems }
}
if ($Checks -contains 'V07') {
$cp1Allowed = @(
    'project_progress.md','docs/d26_m1_srs.md','docs/d26_m1_decisions.md',
    'docs/d26_m1_schema_rpc.md','docs/d26_m1_verification.md',
    'docs/d26_m1_cp1_readonly.ps1','docs/d26_m1_cp1_readonly.sql',
    'docs/d26_m1_cp1_handover.md','.gitignore','USERS.md',
    'third_party/printing/android/.gradle/9.6.1/fileHashes/fileHashes.lock',
    'third_party/printing/pubspec.lock'
)
$cp1Changed = @(@(Read-Cp1Git -Arguments @('diff','--name-only','HEAD')) +
    @(Read-Cp1Git -Arguments @('ls-files','--others','--exclude-standard')) | Sort-Object -Unique)
$cp1Whitespace = @(& git --no-optional-locks -C $cp1Root diff --check HEAD -- project_progress.md 'docs/d26_m1_*')
$cp1WhitespaceExit = $LASTEXITCODE
Write-Cp1Evidence 'V07' @{
    changed_paths=$cp1Changed
    unexpected_paths=@($cp1Changed | Where-Object { $_ -notin $cp1Allowed })
    tracked_document_whitespace_exit=$cp1WhitespaceExit
    tracked_document_whitespace_output=$cp1Whitespace
    note='Path allowlist includes authorized ignore repair and staged USERS.md removal, not its contents. Review untracked documents separately; git diff omits their contents.'
}
}
if ($Checks -contains 'V08') {
& git --no-optional-locks -C $cp1Root check-ignore --no-index -q -- USERS.md
$cp1IgnoreExit = $LASTEXITCODE
if ($cp1IgnoreExit -notin @(0,1)) { throw 'Ignore inspection failed.' }
Write-Cp1Evidence 'V08' @{
    local_copy_exists=(Test-Path -LiteralPath (Join-Path $cp1Root 'USERS.md') -PathType Leaf)
    ignore_effective=($cp1IgnoreExit -eq 0)
    tracked_sensitive_paths=@(Read-Cp1Git -Arguments @('ls-files','--','USERS.md','**/USERS.md'))
    staged_sensitive_change=@(Read-Cp1Git -Arguments @('diff','--cached','--name-status','--','USERS.md'))
    sensitive_path_history=@(Read-Cp1Git -Arguments @('log','-3','--format=%h %ci','--','USERS.md'))
    scope='Paths only; no password/token content read. Local protection is separate from historical credential exposure, rotation and distribution gates. This output never proves total remediation.'
}
}
