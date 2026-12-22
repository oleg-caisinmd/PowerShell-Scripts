# Define the OU paths (Distinguished Names) - REMOVE CN=
$OUs = @(
    "--"
)

# Collect results
$results = @()

foreach ($ou in $OUs) {
    # Get computers from the current OU
    $computers = Get-ADComputer -SearchBase $ou -Filter * -Property Name |
                 Select-Object -ExpandProperty Name

    if (-not $computers) {
        Write-Host "No computers found in $ou" -ForegroundColor Cyan
        continue
    }

    foreach ($computer in $computers) {
        # Check if computer is reachable (ping test)
        if (Test-Connection -ComputerName $computer -Count 1 -Quiet) {
            try {
                # Get disk C info remotely
                $disk = Get-CimInstance -ClassName Win32_LogicalDisk -ComputerName $computer -Filter "DeviceID='C:'"

                if ($disk) {
                    # Extract only the OU name for readability
                    $ouName = ($ou -split ",")[0] -replace "^OU="

                    $results += [PSCustomObject]@{
                        OU           = $ouName
                        ComputerName = $computer
                        SizeGB       = [math]::Round($disk.Size / 1GB, 2)
                        FreeGB       = [math]::Round($disk.FreeSpace / 1GB, 2)
                        FreePercent  = [math]::Round(($disk.FreeSpace / $disk.Size) * 100, 2)
                    }
                }
            }
            catch {
                Write-Host "Failed to query $computer" -ForegroundColor Yellow
            }
        }
        else {
            Write-Host "$computer is not reachable. Skipping..." -ForegroundColor Red
        }
    }
}

# Show results in console
$results | Format-Table -Property OU, ComputerName, SizeGB, FreeGB, FreePercent -AutoSize
