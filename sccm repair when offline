Stop-Service ccmexec -force
Stop-Service winmgmt -force

Remove-Item "C:\Windows\System32\wbem\Repository" -Recurse -Force -Confirm:$false

Start-Service winmgmt
Start-Service ccmexec
Start-Sleep -s 5

Start-Process C:\Windows\CCM\CCMRepair.exe
