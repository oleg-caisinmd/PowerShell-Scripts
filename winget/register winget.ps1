Invoke-Command -ComputerName === -ScriptBlock {
    $SourcePath = Join-Path $env:TEMP 'source.msix'

    # Download the clean source package
    Invoke-WebRequest -Uri 'https://cdn.winget.microsoft.com/cache/source.msix' -OutFile $SourcePath

    # Install/update the source package
    Add-AppxPackage -Path $SourcePath -ForceApplicationShutdown -ForceUpdateFromAnyVersion

    # Re-register Desktop App Installer (Winget)
    Add-AppxPackage -RegisterByFamilyName -MainPackage Microsoft.DesktopAppInstaller_8wekyb3d8bbwe
}