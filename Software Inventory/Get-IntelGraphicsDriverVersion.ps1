Invoke-Command -ComputerName === -ScriptBlock {
    Get-WmiObject Win32_PnPSignedDriver |
    Where-Object { $_.DeviceName -like "*Intel*" -and $_.DeviceClass -eq "DISPLAY" } |
    Select-Object DeviceName, DriverVersion, DriverDate
}
