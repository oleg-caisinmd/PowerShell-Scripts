<#
.SYNOPSIS
    Remote Zoom Uninstaller
.DESCRIPTION
    Uninstalls Zoom from one or more remote computers.
    Supports both machine-wide (HKLM) and per-user (HKCU) installations.
#>

[CmdletBinding()]
param (
    [Parameter(Mandatory, ValueFromPipeline)]
    [string[]]$ComputerName,

    [Parameter()]
    [System.Management.Automation.PSCredential]$Credential
)

begin {
    $Results = [System.Collections.Generic.List[PSObject]]::new()

    $UninstallBlock = {
        $found   = $false
        $success = $false
        $message = ""

        # --- 1. Machine-wide uninstall (HKLM, both 64-bit and 32-bit) ---
        $regPaths = @(
            "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall",
            "HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall"
        )

        foreach ($regPath in $regPaths) {
            $keys = Get-ChildItem $regPath -ErrorAction SilentlyContinue |
                    Where-Object { (Get-ItemProperty $_.PSPath -ErrorAction SilentlyContinue).DisplayName -like "*Zoom*" }

            foreach ($key in $keys) {
                $props = Get-ItemProperty $key.PSPath
                $found = $true
                Write-Host "  [HKLM] Found: $($props.DisplayName) v$($props.DisplayVersion)"

                $uninstallString = $props.UninstallString
                if ($uninstallString) {
                    # Build silent uninstall command
                    if ($uninstallString -match "msiexec") {
                        $args = ($uninstallString -replace "msiexec.exe","").Trim() + " /quiet /norestart"
                        Start-Process "msiexec.exe" -ArgumentList $args -Wait -ErrorAction Stop
                    } else {
                        # EXE-based uninstaller (Zoom's own)
                        $exe  = ($uninstallString -replace '"','').Split(" ")[0]
                        Start-Process $exe -ArgumentList "/uninstall /silent" -Wait -ErrorAction Stop
                    }
                    $success = $true
                    $message += "Machine-wide uninstall OK. "
                }
            }
        }

        # --- 2. Per-user installations (HKCU of all local profiles) ---
        $profilesPath = "$env:SystemDrive\Users"
        $profileDirs  = Get-ChildItem $profilesPath -Directory -ErrorAction SilentlyContinue |
                        Where-Object { $_.Name -notmatch "^(Public|Default.*|All Users)$" }

        foreach ($profile in $profileDirs) {
            $zoomExe = Join-Path $profile.FullName "AppData\Roaming\Zoom\bin\Zoom.exe"
            $zoomUninstaller = Join-Path $profile.FullName "AppData\Roaming\Zoom\uninstall\Installer.exe"

            if (Test-Path $zoomUninstaller) {
                $found = $true
                Write-Host "  [User: $($profile.Name)] Found Zoom uninstaller"
                Start-Process $zoomUninstaller -ArgumentList "/uninstall" -Wait -ErrorAction SilentlyContinue
                $success = $true
                $message += "User '$($profile.Name)' uninstall OK. "
            } elseif (Test-Path $zoomExe) {
                # Fallback: kill and delete folder
                $found = $true
                Write-Host "  [User: $($profile.Name)] Killing Zoom processes..."
                Get-Process -Name "Zoom*" -ErrorAction SilentlyContinue | Stop-Process -Force
                $zoomDir = Join-Path $profile.FullName "AppData\Roaming\Zoom"
                Remove-Item $zoomDir -Recurse -Force -ErrorAction SilentlyContinue
                $success = $true
                $message += "User '$($profile.Name)' folder removed. "
            }
        }

        # --- 3. Kill leftover processes ---
        Get-Process -Name "Zoom","ZoomOutlookIMPlugin","CptHost" -ErrorAction SilentlyContinue |
            Stop-Process -Force -ErrorAction SilentlyContinue

        # --- 4. Clean up leftover registry keys ---
        Remove-Item "HKLM:\SOFTWARE\Zoom" -Recurse -Force -ErrorAction SilentlyContinue

        if (-not $found) { $message = "Zoom not found on this machine." }

        [PSCustomObject]@{
            Computer = $env:COMPUTERNAME
            Found    = $found
            Success  = $success
            Message  = $message.Trim()
        }
    }
}

process {
    foreach ($Computer in $ComputerName) {
        Write-Host "`n==> Processing: $Computer" -ForegroundColor Cyan

        if ($Computer -eq $env:COMPUTERNAME) {
            # Local execution
            $result = & $UninstallBlock
        } else {
            # Remote execution
            try {
                $sessionParams = @{ ComputerName = $Computer; ErrorAction = "Stop" }
                if ($Credential) { $sessionParams.Credential = $Credential }

                $result = Invoke-Command @sessionParams -ScriptBlock $UninstallBlock
            } catch {
                $result = [PSCustomObject]@{
                    Computer = $Computer
                    Found    = $false
                    Success  = $false
                    Message  = "Connection failed: $_"
                }
            }
        }

        # Display result
        $color = if ($result.Success) { "Green" } elseif (-not $result.Found) { "Yellow" } else { "Red" }
        Write-Host "  Result: $($result.Message)" -ForegroundColor $color
        $Results.Add($result)
    }
}

end {
    Write-Host "`n===== SUMMARY =====" -ForegroundColor Cyan
    $Results | Format-Table Computer, Found, Success, Message -AutoSize
}