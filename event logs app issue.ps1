param(
    [Parameter(Mandatory)]
    [string]$ComputerName,

    [Parameter(Mandatory)]
    [string]$AppName,

    [int]$DaysBack = 5
)

Invoke-Command -ComputerName $ComputerName -ArgumentList $AppName, $DaysBack -ScriptBlock {
    param($AppName, $DaysBack)

    Write-Host "`n=====================================================" -ForegroundColor Cyan
    Write-Host " Event Viewer Search | App: $AppName | Last $DaysBack day(s)" -ForegroundColor Cyan
    Write-Host " Computer: $env:COMPUTERNAME" -ForegroundColor Cyan
    Write-Host "=====================================================" -ForegroundColor Cyan

    $logs = @("Application", "System")

    foreach ($log in $logs) {
        Write-Host "`n=== Log: $log ===" -ForegroundColor Magenta

        $events = Get-WinEvent -FilterHashtable @{
            LogName   = $log
            StartTime = (Get-Date).AddDays(-$DaysBack)
        } -ErrorAction SilentlyContinue |
        Where-Object { $_.Message -match $AppName -or $_.ProviderName -match $AppName }

        if (-not $events) {
            Write-Host "No entries found for '$AppName'." -ForegroundColor Green
            continue
        }

        Write-Host "Found $($events.Count) event(s):" -ForegroundColor Yellow

        $events | ForEach-Object {
            $color = switch ($_.Level) {
                1 { "Red" }     # Critical
                2 { "Red" }     # Error
                3 { "Yellow" }  # Warning
                default { "Gray" }
            }
            Write-Host "`n[$($_.TimeCreated)] [$($_.LevelDisplayName.ToUpper())] ID: $($_.Id) | Source: $($_.ProviderName)" -ForegroundColor $color
            Write-Host "$($_.Message.Substring(0, [Math]::Min(500, $_.Message.Length)))" -ForegroundColor Gray
        }
    }
}