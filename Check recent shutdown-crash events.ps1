
Invoke-Command -ComputerName === -ScriptBlock {
    Get-WinEvent -FilterHashtable @{LogName='System'; ID=41,1074,6006,6008,6009} |
    Select-Object TimeCreated, Id, LevelDisplayName, Message |
    Sort-Object TimeCreated -Descending |
    Select-Object -First 10
}
