#Requires -Version 5.1
<#
.SYNOPSIS
    Deletes all folders inside MSTeams AppData\Local\Packages directory on a remote computer.
#>

[CmdletBinding(SupportsShouldProcess)]
param (
    [Parameter(Mandatory)]
    [string]$ComputerName,

    [Parameter()]
    [System.Management.Automation.PSCredential]$Credential
)

$teamsPackageFolder = "MSTeams_8wekyb3d8bbwe"

$sessionParams = @{ ComputerName = $ComputerName }
if ($Credential) { $sessionParams.Credential = $Credential }

Write-Host "`n[INFO] Connecting to: $ComputerName" -ForegroundColor Cyan

try {
    $session = New-PSSession @sessionParams -ErrorAction Stop
} catch {
    Write-Host "[ERROR] Failed to connect to $ComputerName`: $_" -ForegroundColor Red
    exit 1
}

Invoke-Command -Session $session -ScriptBlock {
    param ($PackageFolder)

    $userProfilesRoot = "C:\Users"
    $profiles = Get-ChildItem -Path $userProfilesRoot -Directory -ErrorAction SilentlyContinue |
                Where-Object { $_.Name -notin @("Public", "Default", "Default User", "All Users") }

    if (-not $profiles) {
        Write-Host "[WARN] No user profiles found under $userProfilesRoot." -ForegroundColor Yellow
        return
    }

    # Kill Teams processes before cleanup
    $teamsProcesses = @("ms-teams", "teams", "MSTeams")
    foreach ($proc in $teamsProcesses) {
        $running = Get-Process -Name $proc -ErrorAction SilentlyContinue
        if ($running) {
            $running | Stop-Process -Force
            Write-Host "[INFO] Stopped process: $proc ($($running.Count) instance(s))" -ForegroundColor Yellow
        }
    }
    Start-Sleep -Seconds 3

    foreach ($profile in $profiles) {
        $targetPath = Join-Path $profile.FullName "AppData\Local\Packages\$PackageFolder"

        if (-not (Test-Path $targetPath)) {
            Write-Host "[SKIP] Not found for user '$($profile.Name)': $targetPath" -ForegroundColor DarkGray
            continue
        }

        $subFolders = Get-ChildItem -Path $targetPath -Directory -ErrorAction SilentlyContinue

        if (-not $subFolders) {
            Write-Host "[INFO] No subfolders to delete for user '$($profile.Name)'." -ForegroundColor Gray
            continue
        }

        Write-Host "`n[USER] $($profile.Name) — $($subFolders.Count) folder(s) found:" -ForegroundColor Cyan

        foreach ($folder in $subFolders) {
            try {
                Remove-Item -Path $folder.FullName -Recurse -Force -ErrorAction Stop
                Write-Host "  [DELETED] $($folder.FullName)" -ForegroundColor Green
            } catch {
                Write-Host "  [ERROR]   $($folder.FullName) — $_" -ForegroundColor Red
            }
        }
    }

    Write-Host "`n[DONE] Cleanup completed on $env:COMPUTERNAME." -ForegroundColor Cyan

} -ArgumentList $teamsPackageFolder

Remove-PSSession -Session $session