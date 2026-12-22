# -------------------------------
# CONFIGURATION
# -------------------------------
$remotePC = "==="       
$localMSI = "C:\Install\node-v20.18.2-x64.msi"  
$remoteMSI = "C:\Install\node-v20.18.2-x64.msi"  
$installDir = "C:\Program Files\sfdx\client\bin"


# -------------------------------
# 1. Check if PC is online
# -------------------------------
if (-not (Test-Connection -ComputerName $remotePC -Count 2 -Quiet)) {
    Write-Host "❌ ${remotePC} is offline or not reachable." -ForegroundColor Red
    exit
}

Write-Host "✅ ${remotePC} is online." -ForegroundColor Green

# -------------------------------
# 2. Copy MSI to remote PC
# -------------------------------
Copy-Item -Path $localMSI -Destination "\\$remotePC\C$\Install\" -Force
Write-Host "✅ MSI copied to ${remotePC}: $remoteMSI"

# -------------------------------
# 3. Install Node.js remotely
# -------------------------------
Invoke-Command -ComputerName $remotePC -ScriptBlock {
    param($msiPath, $installDir)

    if (-Not (Test-Path -Path $installDir)) {
        New-Item -Path $installDir -ItemType Directory -Force
    }

    Write-Host "Installing Node.js..."
    Start-Process msiexec.exe -ArgumentList "/i `"$msiPath`" INSTALLDIR=`"$installDir`" /qn /norestart" -Wait
    Write-Host "✅ Installation finished."
} -ArgumentList $remoteMSI, $installDir

# -------------------------------
# 4. Verify Node.js version
# -------------------------------
$version = Invoke-Command -ComputerName $remotePC -ScriptBlock {
    param($nodePath)
    & "$nodePath\node.exe" -v
} -ArgumentList $installDir

Write-Host "Installed Node.js version on ${remotePC}: $version" -ForegroundColor Cyan
