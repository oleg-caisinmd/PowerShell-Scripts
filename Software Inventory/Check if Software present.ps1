Invoke-Command -ComputerName "===" -ScriptBlock {
    $SoftwareName = "Forti*"
    $Installed = Get-ItemProperty HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\* ,
                                  HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\* |
                 Where-Object { $_.Publisher -match $SoftwareName } |
                 Select-Object DisplayName, DisplayVersion, Publisher

    if ($Installed) {
        Write-Host "[$env:COMPUTERNAME] - $($Installed.DisplayName) ($($Installed.DisplayVersion)) is installed." -ForegroundColor Green
        $Installed
    }
    else {
        Write-Host "[$env:COMPUTERNAME] - $SoftwareName is NOT installed." -ForegroundColor Red
    }
}
