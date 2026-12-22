$pc = "=="
$msi = "putty-64bit-0.85-installer.msi"

# 1. Create C:\Temp remotely
Invoke-Command -ComputerName $pc -ScriptBlock {
    if (-not (Test-Path "C:\Temp")) {
        New-Item -Path "C:\Temp" -ItemType Directory | Out-Null
    }
}

# 2. Copy MSI
Copy-Item $msi "\\$pc\C$\Temp\node-v18.20.6-x64.msi"

# 3. Install MSI remotely
Invoke-Command -ComputerName $pc -ScriptBlock {
    Start-Process msiexec.exe -ArgumentList "/i C:\Temp\putty-64bit-0.85-installer.msi /qn /norestart" -Wait
}
