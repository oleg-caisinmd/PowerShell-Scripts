$pc = "==="  # or IP address

Invoke-Command -ComputerName $pc -ScriptBlock {
    Write-Host "Running DISM Scan..." -ForegroundColor Cyan
    DISM /Online /Cleanup-Image /ScanHealth
    Write-Host "Running DISM Restore..." -ForegroundColor Cyan
    DISM /Online /Cleanup-Image /RestoreHealth
    Write-Host "Running SFC..." -ForegroundColor Cyan
    sfc /scannow
}