$computer  = "==="
$PackageId = "Google.Chrome"

$session = $null

try {
    Write-Host "Connecting to $computer..."
    $session = New-PSSession -ComputerName $computer -ErrorAction Stop

    Write-Host "Installing $PackageId on $computer..."

    $exitCode = Invoke-Command -Session $session -ScriptBlock {
        param($PackageId)

        # Send winget output to the host so it isn't returned as data
        winget install --id $PackageId --exact --silent `
            --accept-package-agreements --accept-source-agreements | Out-Host

        $LASTEXITCODE
    } -ArgumentList $PackageId

    # Safety net: keep only the last item (the exit code)
    $exitCode = @($exitCode)[-1]

    # 0 = success, -1978335189 = already installed / no update available
    $SuccessCodes = @(0, -1978335189)

    if ($SuccessCodes -contains $exitCode) {
        Write-Host "$PackageId is installed or already present on $computer." -ForegroundColor Green
    }
    else {
        Write-Warning "winget returned exit code $exitCode on $computer."
    }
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