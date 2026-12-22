Invoke-Command -ComputerName "--" -ScriptBlock {

    # Step 1: Check system health
    Write-Host "Running: DISM /ScanHealth"
    dism /online /cleanup-image /scanhealth

    # Step 2: Repair system image
    Write-Host "Running: DISM /RestoreHealth"
    dism /online /cleanup-image /restorehealth

    # Step 3: Verify and repair system files
    Write-Host "Running: SFC /Scannow"
    sfc /scannow

    Write-Host "=== Windows Health Check Completed ==="
}