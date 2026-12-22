<#
.SYNOPSIS
    Get installed software.
#>

[CmdletBinding()]
param (
    [Parameter(Mandatory)]
    [string]$ComputerName,

    [Parameter()]
    [PSCredential]$Credential
)

# Build CIM session options
$cimParams = @{
    ComputerName = $ComputerName
    ErrorAction  = 'Stop'
}

if ($Credential) {
    $cimParams['Credential'] = $Credential
}

try {
    Write-Host "Connecting to '$ComputerName'..." -ForegroundColor Cyan

    $session = New-CimSession @cimParams

    $software = Get-CimInstance -CimSession $session -ClassName Win32_Product |
        Select-Object -Property `
            @{ Name = 'SoftwareName';  Expression = { $_.Name } },
            @{ Name = 'ID';            Expression = { $_.IdentifyingNumber } },
            @{ Name = 'InstallState';  Expression = {
                switch ($_.InstallState) {
                    1  { 'Advertised' }
                    2  { 'Absent' }
                    5  { 'Installed' }
                    default { "Unknown ($_)" }
                }
            }} |
        Sort-Object SoftwareName

    if ($software) {
        Write-Host "`nSoftware on '$ComputerName' — $($software.Count) entries found:`n" -ForegroundColor Green
        $software | Format-Table -AutoSize
    } else {
        Write-Warning "No software entries returned from '$ComputerName'."
    }

    Remove-CimSession $session
}
catch [Microsoft.Management.Infrastructure.CimException] {
    Write-Error "CIM connection failed: $_"
}
catch {
    Write-Error "Unexpected error: $_"
}