<#
.SYNOPSIS
    Full system cleanup utility: Temp folders → Disk Cleanup (cleanmgr) → DISM → SFC.
#>

# ─── Remote target — change here only ────────────────────────────────────────
$TargetPC = '==='

# ─── Log file — created on the LOCAL machine, named after the remote device ──
$LogFile = "$env:SystemDrive\Temp\SystemCleanup_${TargetPC}_$(Get-Date -Format 'yyyyMMdd_HHmmss').log"
New-Item -ItemType Directory -Path "$env:SystemDrive\Temp" -Force | Out-Null

function Write-Log {
    param([string]$Message, [string]$Level = 'INFO')
    $ts   = Get-Date -Format 'HH:mm:ss'
    $line = "[$ts] [$Level] $Message"
    Add-Content -Path $LogFile -Value $line
}

Write-Log "Cleanup session started — target: $TargetPC"

Invoke-Command -ComputerName $TargetPC -ScriptBlock {

    Set-StrictMode -Version Latest
    $ErrorActionPreference = 'SilentlyContinue'

    # ─── Console helpers ──────────────────────────────────────────────────────
    function Write-Banner {
        Clear-Host
        Write-Host "`n  ╔══════════════════════════════════════════════╗" -ForegroundColor Cyan
        Write-Host "  ║   System Cleanup Utility                     ║" -ForegroundColor Cyan
        Write-Host "  ║   $(Get-Date -Format 'yyyy-MM-dd  HH:mm:ss')                  ║" -ForegroundColor Cyan
        Write-Host "  ╚══════════════════════════════════════════════╝`n" -ForegroundColor Cyan
    }

    function Write-StepHeader {
        param([int]$Num, [string]$Title)
        $line = '─' * 62
        Write-Host "`n$line" -ForegroundColor Cyan
        Write-Host "  STEP $Num / 4  ·  $Title" -ForegroundColor Cyan
        Write-Host "$line" -ForegroundColor Cyan
    }

    function Write-Action { param([string]$Text) Write-Host "  → $Text" -ForegroundColor DarkGray }
    function Write-OK     { param([string]$T)    Write-Host "    ✔  $T" -ForegroundColor Green  }
    function Write-Warn   { param([string]$T)    Write-Host "    ⚠  $T" -ForegroundColor Yellow }
    function Write-Fail   { param([string]$T)    Write-Host "    ✘  $T" -ForegroundColor Red    }

    function Get-FolderSizeMB {
        param([string]$Path)
        if (-not (Test-Path $Path)) { return 0 }
        $bytes = (Get-ChildItem $Path -Recurse -Force -ErrorAction SilentlyContinue |
                  Measure-Object -Property Length -Sum).Sum
        [math]::Round($bytes / 1MB, 1)
    }

    $freedMB = 0
    function Add-Freed { param([double]$MB) $script:freedMB += $MB }


    # ══════════════════════════════════════════════════════════════════════════
    # STEP 1 – TEMP FOLDERS
    # ══════════════════════════════════════════════════════════════════════════
    function Invoke-TempCleanup {
        Write-StepHeader 1 'Temp Folder Cleanup'

        $folders = [System.Collections.Generic.List[PSCustomObject]]@(
            [PSCustomObject]@{ Path = $env:TEMP;             Label = 'User TEMP  (%TEMP%)'  }
            [PSCustomObject]@{ Path = $env:TMP;              Label = 'User TMP   (%TMP%)'   }
            [PSCustomObject]@{ Path = 'C:\Windows\Temp';     Label = 'Windows Temp'         }
            [PSCustomObject]@{ Path = 'C:\Windows\Prefetch'; Label = 'Prefetch'             }
        )

        Get-ChildItem 'C:\Users' -Directory -ErrorAction SilentlyContinue |
            ForEach-Object {
                $candidate = Join-Path $_.FullName 'AppData\Local\Temp'
                if (Test-Path $candidate) {
                    $folders.Add([PSCustomObject]@{
                        Path  = $candidate
                        Label = "LocalAppData\Temp  [$($_.Name)]"
                    })
                }
            }

        foreach ($f in $folders) {
            $path = $f.Path
            if (-not (Test-Path $path)) {
                Write-Action "$($f.Label) — not found, skipping"
                continue
            }

            $beforeMB = Get-FolderSizeMB $path
            Write-Action "$($f.Label)  ($beforeMB MB)  — clearing…"

            Get-ChildItem -Path $path -Force -ErrorAction SilentlyContinue |
                Remove-Item -Recurse -Force -ErrorAction SilentlyContinue

            $afterMB = Get-FolderSizeMB $path
            $savedMB = [math]::Round($beforeMB - $afterMB, 1)
            Add-Freed $savedMB
            Write-OK "Freed $savedMB MB  (${afterMB} MB remaining — files in use)"
        }
    }


    # ══════════════════════════════════════════════════════════════════════════
    # STEP 2 – DISK CLEANUP (cleanmgr)
    # ══════════════════════════════════════════════════════════════════════════
    function Invoke-DiskCleanup {
        Write-StepHeader 2 'Disk Cleanup (cleanmgr)'

        Write-Action 'Configuring cleanmgr registry flags (StateFlags0099)…'
        $regBase = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\VolumeCaches'

        $categories = @(
            'Active Setup Temp Folders','BranchCache','Downloaded Program Files',
            'GameNewsFiles','GameStatisticsFiles','GameUpdateFiles',
            'Internet Cache Files','Memory Dump Files','Offline Pages Files',
            'Old ChkDsk Files','Previous Installations','Recycle Bin',
            'Service Pack Cleanup','Setup Log Files','System error memory dump files',
            'System error minidump files','Temporary Files','Temporary Setup Files',
            'Thumbnail Cache','Update Cleanup','Upgrade Discarded Files',
            'User file versions','Windows Defender',
            'Windows Error Reporting Archive Files','Windows Error Reporting Queue Files',
            'Windows Error Reporting System Archive Files',
            'Windows Error Reporting System Queue Files',
            'Windows ESD installation files','Windows Upgrade Log Files',
            'Device driver packages'
        )

        foreach ($cat in $categories) {
            $key = Join-Path $regBase $cat
            if (Test-Path $key) {
                Set-ItemProperty -Path $key -Name 'StateFlags0099' -Value 2 -Type DWORD -ErrorAction SilentlyContinue
            }
        }
        Write-OK 'Registry flags set'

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


    # ══════════════════════════════════════════════════════════════════════════
    # STEP 3 – DISM
    # ══════════════════════════════════════════════════════════════════════════
    function Invoke-DISM {
        Write-StepHeader 3 'DISM – Windows Image Health'

        Write-Action 'Sub-step A: CheckHealth (fast, ~10 seconds)…'
        $dismA = & dism.exe /Online /Cleanup-Image /CheckHealth 2>&1
        if ($LASTEXITCODE -eq 0) { Write-OK 'CheckHealth: image is repairable or healthy' }
        else                      { Write-Warn "CheckHealth returned exit code $LASTEXITCODE" }

        Write-Action 'Sub-step B: ScanHealth (deeper scan, may take a few minutes)…'
        $dismB       = & dism.exe /Online /Cleanup-Image /ScanHealth 2>&1
        $needsRepair = $dismB | Select-String -Pattern 'corrupt|repairable|component store corruption' -Quiet

        if ($LASTEXITCODE -eq 0 -and -not $needsRepair) {
            Write-OK 'ScanHealth: no component store corruption detected'
        } else {
            Write-Warn 'ScanHealth: corruption detected or scan inconclusive — running RestoreHealth…'
            Write-Action 'Sub-step C: RestoreHealth (may need internet access, ~10–30 min)…'
            $dismC = & dism.exe /Online /Cleanup-Image /RestoreHealth 2>&1
            if ($LASTEXITCODE -eq 0) { Write-OK 'RestoreHealth completed successfully' }
            else                      { Write-Fail "RestoreHealth failed (exit code $LASTEXITCODE)" }
        }
    }


    # ══════════════════════════════════════════════════════════════════════════
    # STEP 4 – SFC
    # ══════════════════════════════════════════════════════════════════════════
    function Invoke-SFC {
        Write-StepHeader 4 'SFC – System File Checker'

        Write-Action 'Running sfc /scannow — this may take 5–15 minutes, please wait…'
        Write-Host '  (SFC output written to CBS.log; summary shown below)' -ForegroundColor DarkGray

        $sfcOutput = & sfc.exe /scannow 2>&1
        $result    = $sfcOutput |
                     Select-String -Pattern 'did not find|found corrupt files and successfully|found corrupt files but was unable' |
                     Select-Object -Last 1

        if     ($result -match 'did not find')          { Write-OK   'SFC: no integrity violations found' }
        elseif ($result -match 'successfully repaired')  { Write-OK   'SFC: corrupt files found and repaired' }
        elseif ($result -match 'unable to fix')          { Write-Fail 'SFC: corrupt files found but could NOT be repaired — review CBS.log' }
        else                                             { Write-Warn "SFC result unclear (exit $LASTEXITCODE) — check CBS.log" }

        Write-Action 'Full SFC log: C:\Windows\Logs\CBS\CBS.log'
    }


    # ══════════════════════════════════════════════════════════════════════════
    # SUMMARY
    # ══════════════════════════════════════════════════════════════════════════
    function Write-Summary {
        $line = '═' * 62
        Write-Host "`n$line"                                                               -ForegroundColor Green
        Write-Host '  CLEANUP COMPLETE'                                                    -ForegroundColor Green
        Write-Host $line                                                                    -ForegroundColor Green
        Write-Host ("  Total space freed (estimate) : {0} MB  ({1} GB)" -f
            [math]::Round($script:freedMB, 1), [math]::Round($script:freedMB / 1024, 2))  -ForegroundColor Cyan
        Write-Host "  Free space on C: now          : $([math]::Round((Get-PSDrive C).Free / 1GB, 2)) GB" -ForegroundColor Cyan
        Write-Host $line                                                                    -ForegroundColor Green

        $reboot = Read-Host "`n  Reboot recommended after DISM/SFC repairs. Reboot now? [Y/N]"
        if ($reboot -match '^[Yy]') {
            Write-Host '  Rebooting in 15 seconds — press Ctrl+C to cancel.' -ForegroundColor Yellow
            Start-Sleep 15
            Restart-Computer -Force
        }

        return [PSCustomObject]@{
            FreedMB   = [math]::Round($script:freedMB, 1)
            CFreeGB   = [math]::Round((Get-PSDrive C).Free / 1GB, 2)
            Timestamp = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss')
        }
    }

    # ─── Run all steps ────────────────────────────────────────────────────────
    Write-Banner
    Invoke-TempCleanup
    Invoke-DiskCleanup
    Invoke-DISM
    Invoke-SFC
    $summary = Write-Summary
    return $summary

}

Write-Log "Cleanup session ended — target: $TargetPC"