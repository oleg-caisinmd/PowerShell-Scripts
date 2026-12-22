Invoke-Command -ComputerName === -ScriptBlock {
    & "C:\Windows\System32\dism.exe" /Online /Cleanup-Image /RestoreHealth
}