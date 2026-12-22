#Requires -Version 5.1
<#
.SYNOPSIS
    One-time PC performance snapshot – CPU, Memory, Disk, Network, Processes & Services.
.DESCRIPTION
    Collects key performance metrics and displays them in the console.
    Run as Administrator for full details (SMART, some WMI counters).
.NOTES
    Author  : IT Admin
    Version : 1.0
#>

Invoke-Command -computername NB-CHI395 -ScriptBlock{

Set-StrictMode -Version Latest
$ErrorActionPreference = 'SilentlyContinue'

# ─── Helpers ──────────────────────────────────────────────────────────────────
function Write-Header {
    param([string]$Title)
    $line = '─' * 60
    Write-Host "`n$line" -ForegroundColor Cyan
    Write-Host "  $Title" -ForegroundColor Cyan
    Write-Host "$line" -ForegroundColor Cyan
}

function Write-KV {
    param([string]$Key, [string]$Value, [string]$Color = 'White')
    Write-Host ("  {0,-30} " -f "${Key}:") -NoNewline -ForegroundColor DarkGray
    Write-Host $Value -ForegroundColor $Color
}

function Get-StatusColor {
    param([double]$Pct)
    if ($Pct -ge 90) { 'Red' }
    elseif ($Pct -ge 75) { 'Yellow' }
    else { 'Green' }
}

# ─── Header ───────────────────────────────────────────────────────────────────
Clear-Host
Write-Host "`n  ╔══════════════════════════════════════════╗" -ForegroundColor Cyan
Write-Host "  ║     PC Performance Snapshot              ║" -ForegroundColor Cyan
Write-Host "  ║     $(Get-Date -Format 'yyyy-MM-dd  HH:mm:ss')               ║" -ForegroundColor Cyan
Write-Host "  ╚══════════════════════════════════════════╝`n" -ForegroundColor Cyan

$os      = Get-CimInstance Win32_OperatingSystem
$cs      = Get-CimInstance Win32_ComputerSystem
$bios    = Get-CimInstance Win32_BIOS

Write-KV 'Computer'       $env:COMPUTERNAME
Write-KV 'Domain / WG'    $cs.Domain
Write-KV 'OS'             "$($os.Caption) ($($os.OSArchitecture))"
Write-KV 'Build'          $os.BuildNumber
Write-KV 'BIOS'           $bios.SMBIOSBIOSVersion
Write-KV 'Uptime'         "$([math]::Round(((Get-Date) - $os.LastBootUpTime).TotalHours,1)) hours  (last boot: $($os.LastBootUpTime.ToString('yyyy-MM-dd HH:mm')))"


# ════════════════════════════════════════════════════════════════════════════════
# 1. CPU
# ════════════════════════════════════════════════════════════════════════════════
Write-Header '1 · CPU'

$cpu      = Get-CimInstance Win32_Processor | Select-Object -First 1
$cpuLoad  = (Get-Counter '\Processor(_Total)\% Processor Time' -SampleInterval 2 -MaxSamples 3).CounterSamples.CookedValue |
            Measure-Object -Average | Select-Object -ExpandProperty Average
$cpuLoad  = [math]::Round($cpuLoad, 1)

Write-KV 'Model'          $cpu.Name.Trim()
Write-KV 'Cores / Threads' "$($cpu.NumberOfCores) cores  /  $($cpu.NumberOfLogicalProcessors) logical"
Write-KV 'Max Speed'      "$([math]::Round($cpu.MaxClockSpeed/1000,2)) GHz"
Write-KV 'Current Load'   "$cpuLoad %" (Get-StatusColor $cpuLoad)
Write-KV 'Temperature'    '(requires HWiNFO/OpenHardwareMonitor – not available via WMI)' DarkGray

# Top 5 CPU consumers
Write-Host "`n  Top 5 processes by CPU time:" -ForegroundColor DarkGray
Get-Process | Sort-Object CPU -Descending | Select-Object -First 5 |
    ForEach-Object {
        Write-Host ("    {0,-28} CPU time: {1,8:N1} s   Threads: {2}" -f
            $_.Name, $_.CPU, $_.Threads.Count) -ForegroundColor White
    }


# ════════════════════════════════════════════════════════════════════════════════
# 2. MEMORY
# ════════════════════════════════════════════════════════════════════════════════
Write-Header '2 · Memory'

$totalGB   = [math]::Round($os.TotalVisibleMemorySize / 1MB, 2)
$freeGB    = [math]::Round($os.FreePhysicalMemory      / 1MB, 2)
$usedGB    = [math]::Round($totalGB - $freeGB, 2)
$memPct    = [math]::Round(($usedGB / $totalGB) * 100, 1)

$pageFile  = Get-CimInstance Win32_PageFileUsage | Select-Object -First 1
$pfUsedMB  = if ($pageFile) { $pageFile.CurrentUsage } else { 'N/A' }
$pfTotalMB = if ($pageFile) { $pageFile.AllocatedBaseSize } else { 'N/A' }

Write-KV 'Total RAM'      "$totalGB GB"
Write-KV 'Used'           "$usedGB GB  ($memPct %)" (Get-StatusColor $memPct)
Write-KV 'Free'           "$freeGB GB"
Write-KV 'Page file used' "$pfUsedMB MB  /  $pfTotalMB MB"

# Physical sticks
$slots = Get-CimInstance Win32_PhysicalMemory
Write-Host "`n  Memory sticks:" -ForegroundColor DarkGray
$slots | ForEach-Object {
    $stickGB = [math]::Round($_.Capacity / 1GB, 0)
    $speed   = if ($_.Speed) { "$($_.Speed) MHz" } else { 'unknown speed' }
    Write-Host ("    Slot {0,-5}  {1} GB  {2}  {3}" -f
        $_.DeviceLocator, $stickGB, $speed, $_.PartNumber.Trim()) -ForegroundColor White
}

# Top 5 memory consumers
Write-Host "`n  Top 5 processes by working set:" -ForegroundColor DarkGray
Get-Process | Sort-Object WorkingSet64 -Descending | Select-Object -First 5 |
    ForEach-Object {
        $mb = [math]::Round($_.WorkingSet64 / 1MB, 1)
        Write-Host ("    {0,-28} {1,8:N1} MB" -f $_.Name, $mb) -ForegroundColor White
    }


# ════════════════════════════════════════════════════════════════════════════════
# 3. DISK I/O & HEALTH
# ════════════════════════════════════════════════════════════════════════════════
Write-Header '3 · Disk I/O & Health'

# Per-disk I/O snapshot (2-second sample)
Write-Host "`n  Disk I/O (2-second sample):" -ForegroundColor DarkGray
try {
    $diskIO = Get-Counter '\PhysicalDisk(*)\% Disk Time',
                           '\PhysicalDisk(*)\Disk Read Bytes/sec',
                           '\PhysicalDisk(*)\Disk Write Bytes/sec' `
              -SampleInterval 2 -MaxSamples 1
    $diskIO.CounterSamples | Where-Object { $_.InstanceName -ne '_total' } |
        Group-Object InstanceName | ForEach-Object {
            $name  = $_.Name
            $busy  = [math]::Round(($_.Group | Where-Object Path -like '*Disk Time*').CookedValue, 1)
            $readK = [math]::Round(($_.Group | Where-Object Path -like '*Read*').CookedValue  / 1KB, 1)
            $wrtK  = [math]::Round(($_.Group | Where-Object Path -like '*Write*').CookedValue / 1KB, 1)
            $color = Get-StatusColor $busy
            Write-Host ("    [{0}]  Busy: {1,5} %   Read: {2,8:N1} KB/s   Write: {3,8:N1} KB/s" -f
                $name, $busy, $readK, $wrtK) -ForegroundColor $color
        }
} catch {
    Write-Host '    Could not read disk counters (run as Administrator).' -ForegroundColor Yellow
}

# Volume info
Write-Host "`n  Volumes:" -ForegroundColor DarkGray
Get-PSDrive -PSProvider FileSystem | Where-Object { $_.Used -or $_.Free } |
    ForEach-Object {
        $totalB = $_.Used + $_.Free
        if ($totalB -gt 0) {
            $pct   = [math]::Round(($_.Used / $totalB) * 100, 1)
            $color = Get-StatusColor $pct
            Write-Host ("    {0}:   {1,6:N1} GB used  /  {2,6:N1} GB total  ({3} %  used)" -f
                $_.Name,
                [math]::Round($_.Used / 1GB, 1),
                [math]::Round($totalB  / 1GB, 1),
                $pct) -ForegroundColor $color
        }
    }

# SMART via Get-PhysicalDisk (Storage module)
Write-Host "`n  Physical disks (SMART status):" -ForegroundColor DarkGray
try {
    Get-PhysicalDisk | ForEach-Object {
        $health = $_.HealthStatus
        $color  = if ($health -eq 'Healthy') { 'Green' } elseif ($health -eq 'Warning') { 'Yellow' } else { 'Red' }
        Write-Host ("    {0,-35} {1,-10} {2,8:N1} GB   {3}" -f
            $_.FriendlyName, $_.MediaType,
            [math]::Round($_.Size / 1GB, 1),
            $health) -ForegroundColor $color
    }
} catch {
    Write-Host '    Get-PhysicalDisk not available.' -ForegroundColor DarkGray
}


# ════════════════════════════════════════════════════════════════════════════════
# 4. NETWORK
# ════════════════════════════════════════════════════════════════════════════════
Write-Header '4 · Network'

# Adapters
Write-Host "`n  Active adapters:" -ForegroundColor DarkGray
Get-NetAdapter | Where-Object Status -eq 'Up' | ForEach-Object {
    $speed = if ($_.LinkSpeed) { $_.LinkSpeed } else { 'unknown' }
    Write-Host ("    {0,-30} {1,-14} {2}" -f $_.Name, $_.InterfaceDescription, $speed) -ForegroundColor White

    $ipv4 = (Get-NetIPAddress -InterfaceIndex $_.ifIndex -AddressFamily IPv4 -ErrorAction SilentlyContinue).IPAddress
    if ($ipv4) { Write-Host ("    {0,-30} IPv4: {1}" -f '', ($ipv4 -join ', ')) -ForegroundColor DarkGray }
}

# Bandwidth snapshot
Write-Host "`n  Bandwidth (2-second sample):" -ForegroundColor DarkGray
try {
    $netIO = Get-Counter '\Network Interface(*)\Bytes Received/sec',
                          '\Network Interface(*)\Bytes Sent/sec' `
             -SampleInterval 2 -MaxSamples 1
    $netIO.CounterSamples | Where-Object CookedValue -gt 0 |
        Group-Object InstanceName | ForEach-Object {
            $recv = [math]::Round(($_.Group | Where-Object Path -like '*Received*').CookedValue / 1KB, 1)
            $sent = [math]::Round(($_.Group | Where-Object Path -like '*Sent*').CookedValue     / 1KB, 1)
            Write-Host ("    {0,-40}  RX: {1,8:N1} KB/s   TX: {2,8:N1} KB/s" -f
                $_.Name, $recv, $sent) -ForegroundColor White
        }
} catch {
    Write-Host '    Could not read network counters.' -ForegroundColor Yellow
}

# Open TCP connections summary
$tcpStates = Get-NetTCPConnection -ErrorAction SilentlyContinue |
    Group-Object State | Sort-Object Count -Descending
Write-Host "`n  TCP connection states:" -ForegroundColor DarkGray
$tcpStates | ForEach-Object {
    Write-Host ("    {0,-20} {1}" -f $_.Name, $_.Count) -ForegroundColor White
}


# ════════════════════════════════════════════════════════════════════════════════
# 5. PROCESSES & SERVICES
# ════════════════════════════════════════════════════════════════════════════════
Write-Header '5 · Processes & Services'

$procs = Get-Process
Write-KV 'Total running processes' $procs.Count

# Processes with high handles or threads
Write-Host "`n  Top 5 by handle count:" -ForegroundColor DarkGray
$procs | Sort-Object HandleCount -Descending | Select-Object -First 5 |
    ForEach-Object {
        Write-Host ("    {0,-28} Handles: {1,6}   Threads: {2}" -f
            $_.Name, $_.HandleCount, $_.Threads.Count) -ForegroundColor White
    }

# Stopped auto-start services (potential issues)
Write-Host "`n  Auto-start services that are NOT running:" -ForegroundColor DarkGray
$badSvc = Get-Service | Where-Object { $_.StartType -eq 'Automatic' -and $_.Status -ne 'Running' }
if ($badSvc) {
    $badSvc | ForEach-Object {
        Write-Host ("    {0,-40} Status: {1}" -f $_.DisplayName, $_.Status) -ForegroundColor Yellow
    }
} else {
    Write-Host '    All automatic services are running.' -ForegroundColor Green
}

# Recently crashed / stopped services (Event Log)
Write-Host "`n  Service control events (last 24 h, errors only):" -ForegroundColor DarkGray
try {
    $svcEvents = Get-WinEvent -FilterHashtable @{
        LogName   = 'System'
        StartTime = (Get-Date).AddHours(-24)
        Level     = 2    # Error
        Id        = 7034,7031,7023  # Service crashed / terminated unexpectedly
    } -MaxEvents 10 -ErrorAction Stop
    $svcEvents | ForEach-Object {
        Write-Host ("    {0}  {1}" -f $_.TimeCreated.ToString('HH:mm'), $_.Message.Split("`n")[0]) -ForegroundColor Red
    }
} catch {
    Write-Host '    No service crash events found in the last 24 hours.' -ForegroundColor Green
}


# ════════════════════════════════════════════════════════════════════════════════
# Footer
# ════════════════════════════════════════════════════════════════════════════════
Write-Host "`n$('─' * 60)" -ForegroundColor DarkGray
Write-Host "  Snapshot complete — $(Get-Date -Format 'HH:mm:ss')" -ForegroundColor DarkGray
Write-Host "$('─' * 60)`n" -ForegroundColor DarkGray

}