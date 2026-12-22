<#
HARD RESET SCRIPT FOR:
- Microsoft Teams
- Windows Audio Stack
- HP EliteBook Audio Services
#>

Invoke-Command -ComputerName === -ScriptBlock {

Write-Host "=== KILLING TEAMS + RELATED PROCESSES ===" -ForegroundColor Cyan

$processes = @(
  "ms-teams",
    "teams",
    "msteams",
    "msedgewebview2",
    "Microsoft.AAD.BrokerPlugin",
    "ShellExperienceHost",
    "Widgets"
)

Get-Process -Name $processes -ErrorAction SilentlyContinue | Stop-Process -Force
Start-Sleep -Seconds 2
Get-Process -Name $processes -ErrorAction SilentlyContinue | Stop-Process -Force

# ===============================
# STOP WINDOWS AUDIO SERVICES
# ===============================
Write-Host "`n=== STOPPING WINDOWS AUDIO SERVICES ===" -ForegroundColor Cyan

$services = @(
    "Audiosrv",
    "AudioEndpointBuilder",
    "BTAGService"
)

foreach ($svc in $services) {
    if (Get-Service -Name $svc -ErrorAction SilentlyContinue) {
        Stop-Service -Name $svc -Force
    }
}

# ===============================
# STOP HP AUDIO SERVICES
# ===============================
Write-Host "`n=== STOPPING HP AUDIO SERVICES ===" -ForegroundColor Cyan

$hpServices = @(
    "HPHotkeyMonitor",
    "HPCommRecovery",
    "HPAudioAnalytics"
)

foreach ($svc in $hpServices) {
    if (Get-Service -Name $svc -ErrorAction SilentlyContinue) {
        Stop-Service -Name $svc -Force
    }
}

# ===============================
# RESET WINDOWS AUDIO ENGINE
# ===============================
Write-Host "`n=== RESETTING AUDIODG ===" -ForegroundColor Cyan
Get-Process -Name "audiodg" -ErrorAction SilentlyContinue | Stop-Process -Force

# ===============================
# NEW TEAMS (MSIX) HARD RESET
# ===============================
Write-Host "`n=== HARD RESET: NEW TEAMS (MSIX) ===" -ForegroundColor Cyan

$teamsPackage = "$env:LOCALAPPDATA\Packages\MSTeams_8wekyb3d8bbwe"

if (Test-Path $teamsPackage) {

    Write-Host "Taking ownership + fixing ACLs..." -ForegroundColor Yellow
    takeown /f "$teamsPackage" /r /d y | Out-Null
    icacls "$teamsPackage" /grant "$($env:USERNAME):(OI)(CI)F" /t /c | Out-Null

    Write-Host "Deleting ALL contents inside package..." -ForegroundColor Yellow
    Get-ChildItem -LiteralPath $teamsPackage -Force |
        Remove-Item -Recurse -Force -ErrorAction Stop

} else {
    Write-Host "New Teams package not found." -ForegroundColor DarkGray
}

# ===============================
# CLASSIC TEAMS HARD RESET
# ===============================
Write-Host "`n=== HARD RESET: CLASSIC TEAMS ===" -ForegroundColor Cyan

$classicTeams = "$env:APPDATA\Microsoft\Teams"

if (Test-Path $classicTeams) {
    Write-Host "Deleting Classic Teams cache..." -ForegroundColor Yellow
    Remove-Item "$classicTeams\*" -Recurse -Force -ErrorAction SilentlyContinue
} else {
    Write-Host "Classic Teams not installed." -ForegroundColor DarkGray
}

# ===============================
# RESTART WINDOWS AUDIO SERVICES
# ===============================
Write-Host "`n=== RESTARTING WINDOWS AUDIO SERVICES ===" -ForegroundColor Cyan

foreach ($svc in $services) {
    if (Get-Service -Name $svc -ErrorAction SilentlyContinue) {
        Start-Service -Name $svc
    }
}

# ===============================
# RESTART HP AUDIO SERVICES
# ===============================
Write-Host "`n=== RESTARTING HP AUDIO SERVICES ===" -ForegroundColor Cyan

foreach ($svc in $hpServices) {
    if (Get-Service -Name $svc -ErrorAction SilentlyContinue) {
        Start-Service -Name $svc
    }
}

Write-Host "`n=== RESET COMPLETE ===" -ForegroundColor Green
Write-Host "Launch Microsoft Teams — folders will be rebuilt cleanly." -ForegroundColor Green
Write-Host "If audio breaks again after sleep, Realtek APO cleanup is next." -ForegroundColor Cyan

}
