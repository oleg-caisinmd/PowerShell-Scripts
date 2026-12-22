Invoke-Command -ComputerName ==== -ScriptBlock {
# --- Clean Group Policy cache safely ---
Write-Host "Cleaning Group Policy cache..." -ForegroundColor Cyan

# Stop policy engine indirectly (no need to stop gpsvc)
taskkill /IM mmc.exe /F -ErrorAction SilentlyContinue

# Remove broken policy folders
Remove-Item -Recurse -Force "$env:windir\System32\GroupPolicy" -ErrorAction SilentlyContinue
Remove-Item -Recurse -Force "$env:windir\System32\GroupPolicyUsers" -ErrorAction SilentlyContinue

# Recreate empty policy folders
New-Item -ItemType Directory -Path "$env:windir\System32\GroupPolicy" -Force | Out-Null
New-Item -ItemType Directory -Path "$env:windir\System32\GroupPolicyUsers" -Force | Out-Null

# Remove corrupted registry policy entries
Write-Host "Cleaning registry-based policies..." -ForegroundColor Cyan
reg delete "HKLM\Software\Policies" /f | Out-Null
reg delete "HKCU\Software\Policies" /f | Out-Null

}
