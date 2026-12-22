#Requires -Version 5.1
<#
.SYNOPSIS
    Full system cleanup: Temp folders → Disk Cleanup → DISM → SFC
.DESCRIPTION
    Runs all cleanup steps sequentially with progress reporting.
    Can be run as a standard user (some steps may have limited access).
    Use -ComputerName to run remotely via WinRM.
.EXAMPLE
    Local  : .\Invoke-SystemCleanup.ps1
    Remote : .\Invoke-SystemCleanup.ps1 -ComputerName PC01,PC02
    Remote : .\Invoke-SystemCleanup.ps1 -ComputerName PC01 -Credential (Get-Credential)
.NOTES
    Version : 1.1
    Each step is logged and skippable on error.
#>

param(
    [string[]]$ComputerName,
    [System.Management.Automation.PSCredential]$Credential
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'SilentlyContinue'

# ─── Log file ─────────────────────────────────────────────────────────────────
$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$LogFile   = Join-Path $ScriptDir "SystemCleanup_$(Get-Date -Format 'yyyyMMdd_HHmmss').log"

function Write-Log {
    param([string]$Message, [string]$Level = 'INFO')
    $ts   = Get-Date -Format 'HH:mm:ss'
    $line = "[$ts] [$Level] $Message"
    Add-Content -Path $LogFile -Value $line
    # also echo to console via Write-Step / Write-Result
}

# ─── Console helpers ──────────────────────────────────────────────────────────
function Write-Banner {
    Clear-Host
    Write-Host "`n  ╔══════════════════════════════════════════════╗" -ForegroundColor Cyan
    Write-Host "  ║   System Cleanup Utility                     ║" -ForegroundColor Cyan
    Write-Host "  ║   $(Get-Date -Format 'yyyy-MM-dd  HH:mm:ss')                  ║" -ForegroundColor Cyan
    Write-Host "  ║   Log → $LogFile" -ForegroundColor DarkCyan
    Write-Host "  ╚══════════════════════════════════════════════╝`n" -ForegroundColor Cyan
}

function Write-StepHeader {
    param([int]$Num, [string]$Title)
    $line = '─' * 62
    Write-Host "`n$line" -ForegroundColor Cyan
    Write-Host "  STEP $Num / 4  ·  $Title" -ForegroundColor Cyan
    Write-Host "$line" -ForegroundColor Cyan
    Write-Log "=== STEP $Num : $Title ==="
}

function Write-Action {
    param([string]$Text)
    Write-Host "  → $Text" -ForegroundColor DarkGray
    Write-Log $Text
}

function Write-OK    { param([string]$T) Write-Host "    ✔  $T" -ForegroundColor Green;  Write-Log "OK : $T" }
function Write-Warn  { param([string]$T) Write-Host "    ⚠  $T" -ForegroundColor Yellow; Write-Log "WARN : $T" 'WARN' }
function Write-Fail  { param([string]$T) Write-Host "    ✘  $T" -ForegroundColor Red;    Write-Log "FAIL : $T" 'ERROR' }

function Get-FolderSizeMB {
    param([string]$Path)
    if (-not (Test-Path $Path)) { return 0 }
    $bytes = (Get-ChildItem $Path -Recurse -Force -ErrorAction SilentlyContinue |
              Measure-Object -Property Length -Sum).Sum
    [math]::Round($bytes / 1MB, 1)
}

# ─── Track freed space ────────────────────────────────────────────────────────
$freedMB = 0
function Add-Freed { param([double]$MB) $script:freedMB += $MB }


# ══════════════════════════════════════════════════════════════════════════════
# STEP 1 – TEMP FOLDERS
# ══════════════════════════════════════════════════════════════════════════════
function Invoke-TempCleanup {
    Write-StepHeader 1 'Temp Folder Cleanup'

    $folders = @(
        @{ Path = $env:TEMP;                          Label = 'User TEMP  (%TEMP%)' }
        @{ Path = $env:TMP;                           Label = 'User TMP   (%TMP%)' }
        @{ Path = 'C:\Windows\Temp';                  Label = 'Windows Temp' }
        @{ Path = 'C:\Windows\Prefetch';              Label = 'Prefetch' }
        @{ Path = "$env:LOCALAPPDATA\Temp";           Label = 'LocalAppData\Temp' }
        @{ Path = "$env:LOCALAPPDATA\Microsoft\Windows\INetCache"; Label = 'IE / Edge cache' }
        @{ Path = "$env:LOCALAPPDATA\Google\Chrome\User Data\Default\Cache"; Label = 'Chrome cache' }
        @{ Path = "$env:LOCALAPPDATA\Mozilla\Firefox\Profiles"; Label = 'Firefox cache' }
    )

    foreach ($f in $folders) {
        $path = $f.Path
        if (-not (Test-Path $path)) {
            Write-Action "$($f.Label) — not found, skipping"
            continue
        }
        $beforeMB = Get-FolderSizeMB $path
        Write-Action "$($f.Label)  ($beforeMB MB)  — clearing…"

        Get-ChildItem -Path $path -Recurse -Force -ErrorAction SilentlyContinue |
            Remove-Item -Recurse -Force -ErrorAction SilentlyContinue

        $afterMB  = Get-FolderSizeMB $path
        $savedMB  = [math]::Round($beforeMB - $afterMB, 1)
        Add-Freed $savedMB
        Write-OK "Freed $savedMB MB  (${afterMB} MB remaining — files in use)"
    }

}


# ══════════════════════════════════════════════════════════════════════════════
# STEP 2 – DISK CLEANUP (cleanmgr)
# ══════════════════════════════════════════════════════════════════════════════
function Invoke-DiskCleanup {
    Write-StepHeader 2 'Disk Cleanup (cleanmgr)'

    # Configure cleanmgr to run silently with all categories selected
    Write-Action 'Configuring cleanmgr registry flags (StateFlags0099)…'
    $regBase = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\VolumeCaches'

    $categories = @(
        'Active Setup Temp Folders'
        'BranchCache'
        'Downloaded Program Files'
        'GameNewsFiles'
        'GameStatisticsFiles'
        'GameUpdateFiles'
        'Internet Cache Files'
        'Memory Dump Files'
        'Offline Pages Files'
        'Old ChkDsk Files'
        'Previous Installations'
        'Recycle Bin'
        'Service Pack Cleanup'
        'Setup Log Files'
        'System error memory dump files'
        'System error minidump files'
        'Temporary Files'
        'Temporary Setup Files'
        'Thumbnail Cache'
        'Update Cleanup'
        'Upgrade Discarded Files'
        'User file versions'
        'Windows Defender'
        'Windows Error Reporting Archive Files'
        'Windows Error Reporting Queue Files'
        'Windows Error Reporting System Archive Files'
        'Windows Error Reporting System Queue Files'
        'Windows ESD installation files'
        'Windows Upgrade Log Files'
    )

    foreach ($cat in $categories) {
        $key = Join-Path $regBase $cat
        if (Test-Path $key) {
            Set-ItemProperty -Path $key -Name 'StateFlags0099' -Value 2 -Type DWORD -ErrorAction SilentlyContinue
        }
    }
    Write-OK 'Registry flags set'

    # Free space before
    $driveBefore = (Get-PSDrive C).Free

    Write-Action 'Running cleanmgr /sagerun:99 — please wait, this may take several minutes…'
    try {
        $proc = Start-Process cleanmgr.exe -ArgumentList '/sagerun:99' -Wait -PassThru
        if ($proc.ExitCode -eq 0) {
            $driveAfter = (Get-PSDrive C).Free
            $savedMB    = [math]::Round(($driveAfter - $driveBefore) / 1MB, 1)
            if ($savedMB -gt 0) { Add-Freed $savedMB }
            Write-OK "Disk Cleanup completed  (exit code 0)  — approx. $savedMB MB freed on C:"
        } else {
            Write-Warn "cleanmgr exited with code $($proc.ExitCode)"
        }
    } catch {
        Write-Fail "cleanmgr failed: $_"
    }
}


# ══════════════════════════════════════════════════════════════════════════════
# STEP 3 – DISM (Component Store Health)
# ══════════════════════════════════════════════════════════════════════════════
function Invoke-DISM {
    Write-StepHeader 3 'DISM – Windows Image Health'

    # Sub-step A: CheckHealth (fast, no network)
    Write-Action 'Sub-step A: CheckHealth (fast, ~10 seconds)…'
    $dismA = & dism.exe /Online /Cleanup-Image /CheckHealth 2>&1
    Write-Log ($dismA -join "`n")
    if ($LASTEXITCODE -eq 0) {
        Write-OK 'CheckHealth: image is repairable or healthy'
    } else {
        Write-Warn "CheckHealth returned exit code $LASTEXITCODE"
    }

    # Sub-step B: ScanHealth (deeper scan, ~2–5 min)
    Write-Action 'Sub-step B: ScanHealth (deeper scan, may take a few minutes)…'
    $dismB = & dism.exe /Online /Cleanup-Image /ScanHealth 2>&1
    Write-Log ($dismB -join "`n")

    $needsRepair = $dismB | Select-String -Pattern 'corrupt|repairable|component store corruption' -Quiet
    if ($LASTEXITCODE -eq 0 -and -not $needsRepair) {
        Write-OK 'ScanHealth: no component store corruption detected'
    } else {
        Write-Warn 'ScanHealth: corruption detected or scan inconclusive — running RestoreHealth…'
        $needsRestore = $true
    }

    # Sub-step C: RestoreHealth (only if needed, ~10–30 min, needs internet or WSUS)
    if ($needsRestore -or ($dismB | Select-String 'The component store is repairable' -Quiet)) {
        Write-Action 'Sub-step C: RestoreHealth (downloading repair files — needs internet access)…'
        $dismC = & dism.exe /Online /Cleanup-Image /RestoreHealth 2>&1
        Write-Log ($dismC -join "`n")
        if ($LASTEXITCODE -eq 0) {
            Write-OK 'RestoreHealth completed successfully'
        } else {
            Write-Fail "RestoreHealth failed (exit code $LASTEXITCODE) — check log for details"
        }
    } else {
        Write-OK 'RestoreHealth skipped — component store is healthy'
    }
}


# ══════════════════════════════════════════════════════════════════════════════
# STEP 4 – SFC (System File Checker)
# ══════════════════════════════════════════════════════════════════════════════
function Invoke-SFC {
    Write-StepHeader 4 'SFC – System File Checker'

    Write-Action 'Running sfc /scannow — this may take 5–15 minutes, please wait…'
    Write-Host '  (SFC output is written to CBS.log; summary shown below)' -ForegroundColor DarkGray

    $sfcOutput = & sfc.exe /scannow 2>&1
    Write-Log ($sfcOutput -join "`n")

    # Parse result
    $result = $sfcOutput | Select-String -Pattern 'did not find|found corrupt files and successfully|found corrupt files but was unable' | Select-Object -Last 1

    if ($result -match 'did not find') {
        Write-OK 'SFC: no integrity violations found'
    } elseif ($result -match 'successfully repaired') {
        Write-OK 'SFC: corrupt files found and repaired'
    } elseif ($result -match 'unable to fix') {
        Write-Fail 'SFC: corrupt files found but could NOT be repaired — review C:\Windows\Logs\CBS\CBS.log'
    } else {
        Write-Warn "SFC result unclear — exit code: $LASTEXITCODE. Check CBS.log for details."
    }

    Write-Action "Full SFC log: C:\Windows\Logs\CBS\CBS.log"
}


# ══════════════════════════════════════════════════════════════════════════════
# SUMMARY
# ══════════════════════════════════════════════════════════════════════════════
function Write-Summary {
    $line = '═' * 62
    Write-Host "`n$line" -ForegroundColor Green
    Write-Host '  CLEANUP COMPLETE' -ForegroundColor Green
    Write-Host $line -ForegroundColor Green
    Write-Host ("  Total space freed (estimate) : {0} MB  ({1} GB)" -f
        [math]::Round($script:freedMB,1), [math]::Round($script:freedMB/1024,2)) -ForegroundColor Cyan

    $cFree = [math]::Round((Get-PSDrive C).Free / 1GB, 2)
    Write-Host "  Free space on C: now          : $cFree GB" -ForegroundColor Cyan
    Write-Host "  Log file saved to             : $LogFile" -ForegroundColor DarkGray
    Write-Host $line -ForegroundColor Green

    $reboot = Read-Host "`n  Reboot recommended after DISM/SFC repairs. Reboot now? [Y/N]"
    if ($reboot -match '^[Yy]') {
        Write-Host '  Rebooting in 15 seconds — press Ctrl+C to cancel.' -ForegroundColor Yellow
        Start-Sleep 15
        Restart-Computer -Force
    }
}


# ══════════════════════════════════════════════════════════════════════════════
# REMOTE EXECUTION
# ══════════════════════════════════════════════════════════════════════════════
function Invoke-RemoteCleanup {
    
        # With explicit credentials
        Invoke-RemoteCleanup -ComputerName NB-CHI381 -Credential (Get-Credential)
    #>
    param(
        [Parameter(Mandatory)]
        [string[]]$ComputerName,
        [System.Management.Automation.PSCredential]$Credential
    )

    $invokeParams = @{
        ComputerName = $ComputerName
        FilePath     = $PSCommandPath
        ErrorAction  = 'Continue'
    }
    if ($Credential) { $invokeParams.Credential = $Credential }

    Write-Host "`n  Starting remote cleanup on: $($ComputerName -join ', ')" -ForegroundColor Cyan

    Invoke-Command @invokeParams | ForEach-Object {
        Write-Host "  [$($_.PSComputerName)]  $_"
    }

    Write-Host "`n  Remote cleanup finished." -ForegroundColor Green
}


# ══════════════════════════════════════════════════════════════════════════════
# MAIN  —  local run or remote dispatch based on -ComputerName parameter
# ══════════════════════════════════════════════════════════════════════════════

if ($ComputerName) {
    $remoteParams = @{ ComputerName = $ComputerName }
    if ($Credential) { $remoteParams.Credential = $Credential }
    Invoke-RemoteCleanup @remoteParams
} else {
    Write-Banner
    Invoke-TempCleanup
    Invoke-DiskCleanup
    Invoke-DISM
    Invoke-SFC
    Write-Summary
}