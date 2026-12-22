$targetPC   = "==="
$targetUser = "5"   # or just "username"

Invoke-Command -ComputerName $targetPC -ScriptBlock {
    param($user)

    # Resolve profile path
    $sid     = (New-Object System.Security.Principal.NTAccount($user)).Translate(
                    [System.Security.Principal.SecurityIdentifier]).Value
    $profile = (Get-ItemProperty "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\ProfileList\$sid").ProfileImagePath

    Write-Host "[1] Killing OneDrive..." -ForegroundColor Cyan
    Get-Process -Name "OneDrive" -ErrorAction SilentlyContinue | Stop-Process -Force
    Start-Sleep -Seconds 2

    Write-Host "[2] Removing sync databases..." -ForegroundColor Cyan
    $dbPath = "$profile\AppData\Local\Microsoft\OneDrive"
    Get-ChildItem "$dbPath\*.db" -Recurse -ErrorAction SilentlyContinue | Remove-Item -Force
    Remove-Item "$profile\AppData\Local\Microsoft\OneDrive\settings" -Recurse -Force -ErrorAction SilentlyContinue

    Write-Host "[3] Clearing registry keys..." -ForegroundColor Cyan
    $regPath = "Registry::HKEY_USERS\$sid\Software\Microsoft\OneDrive"
    if (Test-Path $regPath) {
        Remove-Item $regPath -Recurse -Force -ErrorAction SilentlyContinue
    }

    Write-Host "[4] Running OneDrive /reset..." -ForegroundColor Cyan
    $odExe = "$profile\AppData\Local\Microsoft\OneDrive\OneDrive.exe"
    if (-not (Test-Path $odExe)) {
        # Fallback: system-wide install path
        $odExe = "C:\Program Files\Microsoft OneDrive\OneDrive.exe"
    }
    Start-Process -FilePath $odExe -ArgumentList "/reset" -NoNewWindow

    Write-Host "[5] Waiting 30s for reset to complete..." -ForegroundColor Yellow
    Start-Sleep -Seconds 30

    Write-Host "[6] Relaunching OneDrive..." -ForegroundColor Cyan
    Start-Process -FilePath $odExe -NoNewWindow

    Start-Sleep -Seconds 5
    $proc = Get-Process -Name "OneDrive" -ErrorAction SilentlyContinue
    if ($proc) {
        Write-Host "[OK] OneDrive running (PID $($proc.Id))" -ForegroundColor Green
    } else {
        Write-Host "[WARN] OneDrive process not detected after relaunch" -ForegroundColor Red
    }

} -ArgumentList $targetUser
