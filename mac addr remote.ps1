Invoke-Command -ComputerName === -ScriptBlock {
    Get-NetAdapter -Name "Wi-Fi" | Select Name, MacAddress
}
