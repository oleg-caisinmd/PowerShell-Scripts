Invoke-Command -ComputerName "===" -ScriptBlock {

    Write-Host "=== System Model ===" -ForegroundColor Cyan
    Get-CimInstance Win32_ComputerSystem | Select-Object Manufacturer, Model

Write-Host "=== CPU Info ===" -ForegroundColor Green
Get-CimInstance Win32_Processor | Select-Object  Name, NumberOfCores, NumberOfLogicalProcessors, MaxClockSpeed

Write-Host "`n=== GPU Info ===" -ForegroundColor Green
Get-CimInstance Win32_VideoController | Select-Object AdapterRAM, DriverVersion
 
Write-Host "`n=== Memory Info ===" -ForegroundColor Green
Get-CimInstance Win32_PhysicalMemory | Select-Object Manufacturer, Speed, @{Name="Capacity(GB)";Expression={[math]::round($_.Capacity/1GB,2)}}

}
