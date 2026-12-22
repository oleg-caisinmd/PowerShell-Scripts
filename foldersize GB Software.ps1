Import-Module ActiveDirectory

$site = "Site"   # AD Site name
$computers = Get-ADComputer -Filter * -SearchBase "OU"
$results = @()

foreach ($c in $computers) {
    $pc = $c.Name
    Write-Host "===== Checking $pc =====" -ForegroundColor Cyan

    $status = "Offline"
    $folderSizeGB = "N/A"
    $folderPath = "\\$pc\C$\Windows\SoftwareDistribution"
    $errorMsg = ""

    if (Test-Connection $pc -Count 1 -Quiet) {

        $status = "Online"

        try {
            if (Test-Path $folderPath) {
                $sizeBytes = (Get-ChildItem $folderPath -Recurse -ErrorAction SilentlyContinue |
                              Measure-Object -Property Length -Sum).Sum
                $folderSizeGB = "{0:N2}" -f ($sizeBytes / 1GB)
            }
            else {
                $folderSizeGB = "Not Accessible"
            }
        }
        catch {
            $folderSizeGB = "Error"
            $errorMsg = "Cannot calculate folder size"
        }
    }
    else {
        $errorMsg = "PC offline"
    }

    # Add result to array
    $results += [PSCustomObject]@{
        ComputerName       = $pc
        Status             = $status
        SoftwareDistSizeGB = $folderSizeGB
        FolderPath         = $folderPath
        Error              = $errorMsg
    }

    Write-Host ""
}

# Export results to CSV
$csvPath = "C:\Temp1\SoftwareDistribution_Report.csv"
$results | Export-Csv -Path $csvPath -NoTypeInformation -Encoding UTF8

Write-Host "`nReport saved to: $csvPath" -ForegroundColor Green
