$pc = "==="  # or IP address
Invoke-Command -ComputerName $pc -ScriptBlock {
    UsoClient StartScan
    Start-Sleep -Seconds 15
    UsoClient StartDownload
    Start-Sleep -Seconds 10
    UsoClient StartInstall
}