$computer = "=="
$exePath = "===="

Invoke-Command -ComputerName $computer -ScriptBlock {
    param($path)
    if (Test-Path $path) {
        [System.Diagnostics.FileVersionInfo]::GetVersionInfo($path) | 
            Select-Object FileVersion, ProductVersion
    } else {
        Write-Output "File not found: $path"
    }
} -ArgumentList $exePath
