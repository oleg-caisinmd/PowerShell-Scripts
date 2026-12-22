# ===== SOFTWARE DISTRIBUTION CLEANUP =====

$PC = "==="

Write-Host "Checking $PC..." -ForegroundColor Cyan

# ---- CHECK UPDATE PROCESSES ----
$updateProcesses = Invoke-Command -ComputerName $PC -ScriptBlock {
    Get-Process -Name TiWorker, UsoClient, wuauuserv, wuauclt -ErrorAction SilentlyContinue
}

if ($updateProcesses) {
    Write-Host "⚠️ Updates are currently running on $PC. Cleanup skipped." -ForegroundColor Yellow
    return
}

Write-Host "✔️ No active updates on $PC — safe to continue." -ForegroundColor Green

# ---- STOP SERVICES ----
Write-Host "Stopping Windows Update services on $PC..."
Invoke-Command -ComputerName $PC -ScriptBlock {
    Stop-Service wuauserv -Force
    Stop-Service bits -Force
}

# ---- DELETE CONTENTS INSIDE THE FOLDER ----
Write-Host "Deleting SoftwareDistribution contents on $PC..."
Invoke-Command -ComputerName $PC -ScriptBlock {
    Remove-Item "C:\Windows\SoftwareDistribution\*" -Recurse -Force -ErrorAction SilentlyContinue
}

# ---- START SERVICES ----
Write-Host "Starting Windows Update services on $PC..."
Invoke-Command -ComputerName $PC -ScriptBlock {
    Start-Service wuauserv
    Start-Service bits
}

Write-Host "✔️ Cleanup completed successfully on $PC!" -ForegroundColor Green
