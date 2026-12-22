Invoke-Command -ComputerName === -ScriptBlock {
    $path = "HKLM:\SOFTWARE\Microsoft\Office\ClickToRun\Configuration"
    $version = (Get-ItemProperty $path -ErrorAction SilentlyContinue).VersionToReport
    [PSCustomObject]@{
        OfficeVersion = $version
    }
} | Format-Table -AutoSize