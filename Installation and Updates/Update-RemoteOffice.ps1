# ============================================================
# Remote Microsoft Office Updater
# ============================================================

# --- CONFIGURATION ---
$computerSource = "list"  # "list" = manual list | "csv" = from CSV file
$csvPath        = "C:\Users\"
$computers      = @("===")  # used if $computerSource = "list"

# ============================================================
# STEP 1 — Load computer list
# ============================================================
if ($computerSource -eq "csv") {
    $computers = Import-Csv $csvPath | Select-Object -ExpandProperty ComputerName
    Write-Host "Loaded $($computers.Count) computers from CSV." -ForegroundColor Cyan
} else {
    Write-Host "Using manual computer list ($($computers.Count) PCs)." -ForegroundColor Cyan
}

# ============================================================
# STEP 2 — Audit current Office versions
# ============================================================
Write-Host "`n[1/2] Checking current Office versions..." -ForegroundColor Yellow

$auditResults = Invoke-Command -ComputerName $computers -ErrorAction SilentlyContinue -ScriptBlock {
    $path    = "HKLM:\SOFTWARE\Microsoft\Office\ClickToRun\Configuration"
    $version = (Get-ItemProperty $path -ErrorAction SilentlyContinue).VersionToReport
    $c2r     = "C:\Program Files\Common Files\Microsoft Shared\ClickToRun\OfficeC2RClient.exe"

    [PSCustomObject]@{
        Computer      = $env:COMPUTERNAME
        OfficeVersion = if ($version) { $version } else { "Not found" }
        C2RExists     = Test-Path $c2r
    }
}

$auditResults | Format-Table Computer, OfficeVersion, C2RExists -AutoSize

# ============================================================
# STEP 3 — Trigger update on eligible PCs
# ============================================================
Write-Host "`n[2/2] Triggering Office update on eligible PCs..." -ForegroundColor Yellow

$eligiblePCs = $auditResults | Where-Object { $_.C2RExists -eq $true } | Select-Object -ExpandProperty Computer

if ($eligiblePCs.Count -eq 0) {
    Write-Host "No eligible PCs found (OfficeC2RClient.exe missing on all targets)." -ForegroundColor Red
    exit
}

$updateResults = Invoke-Command -ComputerName $eligiblePCs -ScriptBlock {
    $c2r = "C:\Program Files\Common Files\Microsoft Shared\ClickToRun\OfficeC2RClient.exe"
    try {
        Start-Process -FilePath $c2r `
            -ArgumentList "/update user updatepromptuser=False forceappshutdown=True" `
            -Wait
        "$env:COMPUTERNAME - Update triggered successfully"
    } catch {
        "$env:COMPUTERNAME - ERROR: $_"
    }
}

# ============================================================
# STEP 4 — Summary
# ============================================================
Write-Host "`n===== UPDATE SUMMARY =====" -ForegroundColor Green
$updateResults | ForEach-Object { Write-Host $_ }

Write-Host "`nSkipped (no C2R client):" -ForegroundColor DarkYellow
$auditResults | Where-Object { $_.C2RExists -eq $false } | ForEach-Object {
    Write-Host "  - $($_.Computer)"
}