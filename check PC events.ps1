$ComputerName = "==="

$EventIDs = @(
    41,    # Kernel-Power (unexpected shutdown)
    6008,  # Unexpected shutdown
    1074,  # Planned shutdown/restart
    6006,  # Clean shutdown
    86,    # Thermal zone
    13,    # ACPI thermal
    7,     # Disk error
    51,    # Disk error
    153,   # Disk timeout
    1001   # BugCheck (BSOD)
)

Get-WinEvent -ComputerName $ComputerName -FilterHashtable @{
    LogName = 'System'
    Id      = $EventIDs
} -MaxEvents 200 |
Sort-Object TimeCreated -Descending |
Select-Object TimeCreated, Id, LevelDisplayName, ProviderName, Message |
Format-Table -AutoSize
