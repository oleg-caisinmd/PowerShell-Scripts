$computer = "=="
$msi      = "C:\Install\putty-64bit-0.85-installer.msi"   # adjust to your file
$remote   = "C:\Windows\Temp\$(Split-Path $msi -Leaf)"

$s = New-PSSession -ComputerName $computer

Copy-Item -Path $msi -Destination $remote -ToSession $s

Invoke-Command -Session $s -ScriptBlock {
    param($pkg)
    $p = Start-Process msiexec.exe -ArgumentList "/i `"$pkg`" /qn /norestart /L*v C:\Windows\Temp\putty_install.log" -Wait -PassThru
    "ExitCode: $($p.ExitCode)"
    Remove-Item $pkg -Force
} -ArgumentList $remote

Remove-PSSession $s