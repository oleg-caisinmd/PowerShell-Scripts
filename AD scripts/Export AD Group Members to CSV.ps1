# Export AD Group Members to CSV
# Requires: RSAT / ActiveDirectory module

$GroupName = "VCL"   # <-- change this
$OutputPath = "C:\Temp\$GroupName`_Members.csv"

# Ensure output folder exists
if (-not (Test-Path "C:\Temp")) { New-Item -ItemType Directory -Path "C:\Temp" | Out-Null }

Import-Module ActiveDirectory

Get-ADGroupMember -Identity $GroupName -Recursive |
    Where-Object { $_.objectClass -eq "user" } |
    ForEach-Object {
        Get-ADUser -Identity $_.SamAccountName -Properties DisplayName, EmailAddress
    } |
    Select-Object SamAccountName, DisplayName, EmailAddress |
    Export-Csv -Path $OutputPath -NoTypeInformation -Encoding UTF8

Write-Host "Export complete: $OutputPath" -ForegroundColor Green