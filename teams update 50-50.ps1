# Requires: PowerShell run as Administrator
# Requires: WinRM/PowerShell Remoting enabled on the target computer

$Computer     = '==='
$LocalFolder  = 'C:\Install'
$RemoteFolder = 'C$\Install'
$Bootstrapper = 'C:\Install\teamsbootstrapper.exe'
$Msix         = 'C:\Install\MSTeams-x64.msix'

# --- 1. Validate local source files ---
if (-not (Test-Path -LiteralPath "$LocalFolder\teamsbootstrapper.exe")) {
    throw "Local bootstrapper not found: $LocalFolder\teamsbootstrapper.exe"
}

if (-not (Test-Path -LiteralPath "$LocalFolder\MSTeams-x64.msix")) {
    throw "Local MSIX package not found: $LocalFolder\MSTeams-x64.msix"
}

# --- 2. Create remote folder and copy files ---
$RemotePath = "\\$Computer\$RemoteFolder"

try {
    New-Item -Path $RemotePath -ItemType Directory -Force -ErrorAction Stop |
        Out-Null

    Copy-Item -Path "$LocalFolder\teamsbootstrapper.exe" `
        -Destination $RemotePath -Force -ErrorAction Stop

    Copy-Item -Path "$LocalFolder\MSTeams-x64.msix" `
        -Destination $RemotePath -Force -ErrorAction Stop

    Write-Host "Files copied to $RemotePath" -ForegroundColor Green
}
catch {
    throw "Failed to copy files to $Computer`: $($_.Exception.Message)"
}

# --- 3. Upgrade Teams on the remote computer ---
try {
    $Result = Invoke-Command -ComputerName $Computer -ErrorAction Stop -ScriptBlock {
        param($Bootstrapper, $Msix)

        if (-not (Test-Path -LiteralPath $Bootstrapper)) {
            throw "Bootstrapper not found on remote computer: $Bootstrapper"
        }

        if (-not (Test-Path -LiteralPath $Msix)) {
            throw "MSIX package not found on remote computer: $Msix"
        }

        # Close Teams if it is running
        Get-Process -Name ms-teams -ErrorAction SilentlyContinue |
            Stop-Process -Force

        # Install/upgrade Teams from the offline MSIX
        $Process = Start-Process -FilePath $Bootstrapper `
            -ArgumentList '-p', '-o', $Msix `
            -Wait -PassThru -NoNewWindow

        [PSCustomObject]@{
            Computer = $env:COMPUTERNAME
            ExitCode = $Process.ExitCode
            Result   = if ($Process.ExitCode -eq 0) { 'Success' } else { 'Failed' }
        }
    } -ArgumentList $Bootstrapper, $Msix

    $Result | Format-List

    if ($Result.ExitCode -ne 0) {
        throw "Microsoft Teams upgrade failed on $Computer. Exit code: $($Result.ExitCode)"
    }

    Write-Host "Microsoft Teams upgrade completed successfully on $Computer." -ForegroundColor Green
}
catch {
    throw "Remote Teams upgrade failed on $Computer`: $($_.Exception.Message)"
}

# --- 4. Verify installed version ---
$TeamsInfo = Invoke-Command -ComputerName $Computer -ScriptBlock {
    Get-AppxPackage -Name MSTeams |
        Select-Object Name, Version, InstallLocation
}

$TeamsInfo | Format-List

Write-Host "Microsoft Teams version on $Computer`: $($TeamsInfo.Version)" -ForegroundColor Cyan

# --- 5. Delete the remote install folder ---
try {
    Invoke-Command -ComputerName $Computer -ScriptBlock {
        $InstallFolder = 'C:\Install'

        if (Test-Path -LiteralPath $InstallFolder) {
            Remove-Item -LiteralPath $InstallFolder `
                -Recurse -Force -ErrorAction Stop
        }
    }

    Write-Host "Deleted remote install folder: \\$Computer\C$\Install" -ForegroundColor Green
}
catch {
    Write-Warning "Could not delete the remote install folder on $Computer`: $($_.Exception.Message)"
}