$pc = "==="

Invoke-Command -ComputerName $pc -ScriptBlock {
    Get-DnsClientServerAddress -AddressFamily IPv4 |
    Where-Object { $_.ServerAddresses } |
    Select-Object InterfaceAlias, ServerAddresses
}