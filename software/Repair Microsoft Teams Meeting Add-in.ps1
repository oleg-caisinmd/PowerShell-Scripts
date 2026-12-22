Invoke-Command -ComputerName ==== -ScriptBlock {

    Write-Host "=== KILLING TEAMS + OUTLOOK ===" -ForegroundColor Cyan

    $processes = @(
        "ms-teams",
        "teams",
        "msteams",
        "MicrosoftTeams",
        "outlook"
    )

    1..3 | ForEach-Object {
        Get-Process -Name $processes -ErrorAction SilentlyContinue | Stop-Process -Force
        Start-Sleep -Seconds 2
    }

    Write-Host "=== SEARCHING USER PROFILES FOR TEAMS MEETING ADD-IN ===" -ForegroundColor Cyan

    $excludedProfiles = @(
        'Public',
        'Default',
        'Default User',
        'All Users'
    )

    $profiles = Get-ChildItem 'C:\Users' -Directory |
        Where-Object { $_.Name -notin $excludedProfiles }

    $foundAny = $false

    foreach ($profile in $profiles) {

        $tmaMsiPath = Join-Path $profile.FullName `
            'AppData\Local\Microsoft\MSTeamsMeetingAddin\MicrosoftTeamsMeetingAddinInstaller.msi'

        if (-not (Test-Path $tmaMsiPath)) {
            continue
        }

        $foundAny = $true
        Write-Host "Found Teams Meeting Add-in for user: $($profile.Name)" -ForegroundColor Yellow

        $logDir = Join-Path $profile.FullName 'Downloads'
        if (-not (Test-Path $logDir)) {
            $logDir = $env:TEMP
        }

        try {
            $process = Start-Process msiexec.exe `
                -ArgumentList "/x `"$tmaMsiPath`" /quiet /l `"$logDir\tma-uninstall-$($profile.Name).log`"" `
                -Wait -PassThru -ErrorAction Stop

            if ($process.ExitCode -notin 0,3010,1605) {
                throw "Uninstall failed with exit code $($process.ExitCode)"
            }

            Write-Host "Successfully uninstalled Teams Meeting Add-in for $($profile.Name)" -ForegroundColor Green
            continue
        }
        catch {
            Write-Warning "Uninstall failed for $($profile.Name). Attempting repair..."
        }

        try {
            $process = Start-Process msiexec.exe `
                -ArgumentList "/fa `"$tmaMsiPath`" /quiet /l `"$logDir\tma-repair-$($profile.Name).log`"" `
                -Wait -PassThru -ErrorAction Stop

            if ($process.ExitCode -notin 0,3010) {
                throw "Repair failed with exit code $($process.ExitCode)"
            }

            Write-Host "Repair succeeded for $($profile.Name). Retrying uninstall..."

            $process = Start-Process msiexec.exe `
                -ArgumentList "/x `"$tmaMsiPath`" /quiet /l `"$logDir\tma-uninstall-retry-$($profile.Name).log`"" `
                -Wait -PassThru

            if ($process.ExitCode -in 0,3010,1605) {
                Write-Host "Successfully uninstalled Teams Meeting Add-in for $($profile.Name)" -ForegroundColor Green
            }
            else {
                Write-Error "Retry uninstall failed for $($profile.Name) with exit code $($process.ExitCode)"
            }
        }
        catch {
            Write-Error "Repair and uninstall failed for $($profile.Name): $_"
        }
    }

    if (-not $foundAny) {
        Write-Warning "No Teams Meeting Add-in MSI found in any user profile."
    }

    Write-Host "=== SCRIPT COMPLETE ===" -ForegroundColor Cyan

    # OPTIONAL FIX:
    # If Outlook button is still missing after reinstall, re-register the loader DLL:
    #
    # $dll = 'Microsoft.Teams.AddinLoader.dll'
    # Get-ChildItem 'C:\Users' -Recurse -Filter $dll -ErrorAction SilentlyContinue |
    #     ForEach-Object { regsvr32 /s $_.FullName }

}
