# Define the path to the file containing remote PC names
$pcListFile = "C:\temp\devices.txt"
$PackageId = "Adobe.CreativeCloud"

if (-not (Test-Path $pcListFile)) {
    Write-Host "File $pcListFile not found."
    return
}

$remoteComputers = Get-Content $pcListFile | Where-Object { $_.Trim() }

foreach ($computer in $remoteComputers) {
    $computer = $computer.Trim()

    Write-Host "Connecting to $computer..."

    $session = $null

    try {
        $session = New-PSSession -ComputerName $computer -ErrorAction Stop

        Write-Host "Installing $PackageId on $computer..."

        Invoke-Command -Session $session -ScriptBlock {
            param($PackageId)

            winget install --id $PackageId --exact --silent `
                --accept-package-agreements --accept-source-agreements

            return $LASTEXITCODE
        } -ArgumentList $PackageId
    }
    catch {
        Write-Warning "Failed on ${computer}: $($_.Exception.Message)"
    }
    finally {
        if ($session) {
            Write-Host "Closing session with $computer..."
            Remove-PSSession $session
        }
    }
}