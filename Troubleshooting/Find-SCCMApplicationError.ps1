<#
.SYNOPSIS
    Search SCCM logs on remote PCs for error 0x87d00213
.PARAMETER ComputerNames
    Array of remote computer names to check
.PARAMETER OutputPath
    Path to save the results CSV (optional)
#>

param(
    [Parameter(Mandatory=$true)]
    [string[]]$ComputerNames,

    [Parameter(Mandatory=$false)]
    [string]$OutputPath = "C:\Temp\SCCM_Error_Report_$(Get-Date -Format 'yyyyMMdd_HHmmss').csv"
)

$ErrorCode = "0x87d00213"
$LogsToCheck = @("AppEnforce.log", "AppDiscovery.log", "AppIntentEval.log", "CAS.log", "execmgr.log")
$CCMLogPath  = "C$\Windows\CCM\Logs"
$Results     = [System.Collections.Generic.List[PSObject]]::new()

foreach ($Computer in $ComputerNames) {
    Write-Host "`n[$Computer] Connecting..." -ForegroundColor Cyan

    if (-not (Test-Connection -ComputerName $Computer -Count 1 -Quiet)) {
        Write-Warning "[$Computer] Unreachable — skipping."
        $Results.Add([PSCustomObject]@{
            Computer  = $Computer
            LogFile   = "N/A"
            LineNumber= "N/A"
            Timestamp = "N/A"
            Message   = "HOST UNREACHABLE"
        })
        continue
    }

    foreach ($LogFile in $LogsToCheck) {
        $UNCPath = "\\$Computer\$CCMLogPath\$LogFile"

        if (-not (Test-Path $UNCPath)) {
            Write-Host "  [SKIP] $LogFile not found" -ForegroundColor DarkGray
            continue
        }

        Write-Host "  [CHECK] $LogFile" -ForegroundColor Yellow

        try {
            $Lines = Get-Content -Path $UNCPath -ErrorAction Stop
            $LineNumber = 0

            foreach ($Line in $Lines) {
                $LineNumber++
                if ($Line -match [regex]::Escape($ErrorCode)) {

                    # Try to extract timestamp from SCCM log format
                    # Example: <![LOG[...]LOG]!><time="HH:MM:SS.mmm+zzz" date="MM-DD-YYYY" ...>
                    $Timestamp = "N/A"
                    if ($Line -match 'time="([^"]+)".*date="([^"]+)"') {
                        $Timestamp = "$($Matches[2]) $($Matches[1])"
                    }

                    # Clean up the log message part
                    $Message = $Line
                    if ($Line -match '<!\[LOG\[(.+?)\]LOG\]') {
                        $Message = $Matches[1]
                    }

                    $Results.Add([PSCustomObject]@{
                        Computer   = $Computer
                        LogFile    = $LogFile
                        LineNumber = $LineNumber
                        Timestamp  = $Timestamp
                        Message    = $Message
                    })

                    Write-Host "    [HIT] Line $LineNumber — $Timestamp" -ForegroundColor Red
                }
            }
        }
        catch {
            Write-Warning "  [ERROR] Could not read $LogFile — $($_.Exception.Message)"
        }
    }
}

# --- Output ---
Write-Host "`n--- Summary ---" -ForegroundColor Green
Write-Host "Total hits found: $($Results.Where({ $_.Message -ne 'HOST UNREACHABLE' }).Count)"

if ($Results.Count -gt 0) {
    $Results | Export-Csv -Path $OutputPath -NoTypeInformation -Encoding UTF8
    Write-Host "Results saved to: $OutputPath" -ForegroundColor Green

    # Also display in console
    $Results | Format-Table -AutoSize -Wrap
}
else {
    Write-Host "No occurrences of $ErrorCode found." -ForegroundColor Green
}