invoke-command -computername === -scriptblock { 
# Download the clean source package
Invoke-WebRequest -Uri "https://cdn.winget.microsoft.com/cache/source.msix" -OutFile ".\source.msix"

# Force register it onto your system
Add-AppxPackage -Path ".\source.msix" -ForceApplicationShutdown -ForceUpdateFromAnyVersion


Add-AppxPackage -RegisterByFamilyName -MainPackage Microsoft.DesktopAppInstaller_8wekyb3d8bbwe
}