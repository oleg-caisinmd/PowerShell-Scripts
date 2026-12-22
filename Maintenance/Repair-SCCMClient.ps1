Invoke-Command -ComputerName "===" -ScriptBlock {
# run CCMRepair
Start-Process C:\Windows\CCM\CCMRepair.exe
write-host "CCMRepair triggered, may take a while to complete."
}