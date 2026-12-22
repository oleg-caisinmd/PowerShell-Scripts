# === Input list of computers ===
# Option 1: From text file (one name per line)
#$computers = Get-Content "C:\Temp\computers.txt"

# Option 2: Manually specify list
$computers = @("NB-BUL308")

$results = foreach ($pc in $computers) {

    Write-Host "Checking $pc..." -ForegroundColor Cyan

    try {
        $os = Get-CimInstance -ComputerName $pc Win32_OperatingSystem -ErrorAction Stop
        $cv = Invoke-Command -ComputerName $pc -ScriptBlock {
            Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
        }

        [PSCustomObject]@{
            ComputerName   = $pc
            Edition        = $os.Caption
            Version        = $os.Version
            BuildNumber    = $os.BuildNumber
            DisplayVersion = $cv.DisplayVersion
            ReleaseId      = $cv.ReleaseId
            LastBoot       = $os.LastBootUpTime
            Status         = "OK"
        }
    }
    catch {
        [PSCustomObject]@{
            ComputerName   = $pc
            Edition        = $null
            Version        = $null
            BuildNumber    = $null
            DisplayVersion = $null
            ReleaseId      = $null
            LastBoot       = $null
            Status         = "UNREACHABLE / ACCESS DENIED"
        }
    }
}

$results | Format-Table -AutoSize
