# List of Windows computers
$Computers = @("===")

foreach ($Computer in $Computers) {
    $now = Get-Date -Format "yyyy-MM-dd HH:mm:ss"

    if (Test-Connection -ComputerName $Computer -Count 1 -Quiet) {
        try {
            # CPU Load
            $cpu = Get-WmiObject Win32_Processor -ComputerName $Computer |
                   Measure-Object -Property LoadPercentage -Average |
                   Select-Object -ExpandProperty Average

            # Disk Free Space
            $disks = Get-WmiObject Win32_LogicalDisk -ComputerName $Computer -Filter "DriveType=3" |
                     Select-Object DeviceID,
                                   @{Name="FreeGB";Expression={[math]::Round($_.FreeSpace / 1GB,2)}},
                                   @{Name="TotalGB";Expression={[math]::Round($_.Size / 1GB,2)}}

            # Windows Version + Last Boot Time
            $os = Get-WmiObject Win32_OperatingSystem -ComputerName $Computer |
                  Select-Object Caption, Version, BuildNumber, LastBootUpTime

            # Convert LastBootUpTime to readable format
            $lastBoot = [Management.ManagementDateTimeConverter]::ToDateTime($os.LastBootUpTime)

            # Calculate uptime
            $uptimeSpan = (Get-Date) - $lastBoot
            $uptime = "{0}d {1}h {2}m" -f $uptimeSpan.Days, $uptimeSpan.Hours, $uptimeSpan.Minutes

            Write-Host "=== $Computer ===" -ForegroundColor Cyan
            Write-Host "Checked: $now" 
            Write-Host "Status: ONLINE" -ForegroundColor Green
            Write-Host "Windows: $($os.Caption) Version $($os.Version) (Build $($os.BuildNumber))"
            Write-Host "Uptime: $uptime (since $lastBoot)" -ForegroundColor Magenta
            Write-Host "CPU Load: $cpu %" -ForegroundColor Yellow

            foreach ($d in $disks) {
                Write-Host ("Drive {0}: {1} GB free / {2} GB total" -f $d.DeviceID, $d.FreeGB, $d.TotalGB) -ForegroundColor White
            }
            Write-Host ""
        }
        catch {
            Write-Host "=== $Computer ===" 
            Write-Host "Checked: $now" 
            Write-Host "Status: ONLINE but WMI query failed" -ForegroundColor Yellow
            Write-Host ""
        }
    }
    else {
        Write-Host "=== $Computer ==="
        Write-Host "Checked: $now" 
        Write-Host "Status: OFFLINE" -ForegroundColor Red
        Write-Host ""
    }
}