$pc = "===="
Invoke-Command -ComputerName $pc -ScriptBlock {
    $services = 'wuauserv','cryptsvc','bits','msiserver'
    
    # Stop cleanly, no interactive prompts, ignore if already stopped
    $services | ForEach-Object {
        Stop-Service -Name $_ -Force -ErrorAction SilentlyContinue
    }

    Start-Sleep -Seconds 3

    # Rename folders
    Rename-Item "C:\Windows\SoftwareDistribution" "SoftwareDistribution.old" -ErrorAction SilentlyContinue
    Rename-Item "C:\Windows\System32\catroot2" "catroot2.old" -ErrorAction SilentlyContinue

    Start-Sleep -Seconds 2

    # Start services back
    $services | ForEach-Object {
        Start-Service -Name $_ -ErrorAction SilentlyContinue
    }

    Write-Host "WU components reset done." -ForegroundColor Green
}