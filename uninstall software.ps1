<#
.SYNOPSIS
    Remote Zoom Uninstaller – Machine-Wide (HKLM) Only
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
                Write-Host "  Found: $($props.DisplayName) v$($props.DisplayVersion)"

                $uninstallString = $props.UninstallString
                if ($uninstallString) {
                    try {
                        if ($uninstallString -match "msiexec") {
                            $args = ($uninstallString -replace "msiexec.exe", "").Trim() + " /quiet /norestart"
                            Start-Process "msiexec.exe" -ArgumentList $args -Wait -ErrorAction Stop
                        } else {
                            $exe = ($uninstallString -replace '"', '').Split(" ")[0]
                            Start-Process $exe -ArgumentList "/uninstall /silent" -Wait -ErrorAction Stop
                        }
                        $success = $true
                        $message += "Uninstalled: $($props.DisplayName). "
                    } catch {
                        $message += "Failed to uninstall $($props.DisplayName): $_. "
                    }
                } else {
                    $message += "No UninstallString found for $($props.DisplayName). "
                }
            }
        }

        # Kill leftover Zoom processes
        Get-Process -Name "Zoom","ZoomOutlookIMPlugin","CptHost" -ErrorAction SilentlyContinue |
            Stop-Process -Force -ErrorAction SilentlyContinue

        if (-not $found) { $message = "Zoom not found (HKLM)." }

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
            $result = & $UninstallBlock
        } else {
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

        $color = if ($result.Success) { "Green" } elseif (-not $result.Found) { "Yellow" } else { "Red" }
        Write-Host "  Result: $($result.Message)" -ForegroundColor $color
        $Results.Add($result)
    }
}

end {
    Write-Host "`n===== SUMMARY =====" -ForegroundColor Cyan
    $Results | Format-Table Computer, Found, Success, Message -AutoSize
}