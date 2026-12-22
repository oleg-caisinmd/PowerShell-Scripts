

# Replace with your OU path (one or several)
$ous = @(
  
  'OU'
)

# 1. Get only computers starting with DT- from the OU(s), including sub-OUs
$computers = foreach ($ou in $ous) {
    Get-ADComputer -Filter "Name -like 'DT-*'" -SearchBase $ou -SearchScope Subtree
}
Write-Host "DT- computers found in OU(s): $($computers.Count)"

# 2. Scan each computer, skip the ones that can't be reached
$skipped = New-Object System.Collections.Generic.List[string]

$results = foreach ($c in $computers) {
    $ouPath = ($c.DistinguishedName -split ',',2)[1]
    $base = [ordered]@{ Computer=$c.Name; OU=$ouPath }

    # Skip if not pingable
    if (-not (Test-Connection -ComputerName $c.Name -Count 1 -Quiet)) {
        $skipped.Add($c.Name)
        continue
    }

    # Skip if the remote query fails
    try {
        $profiles = Get-CimInstance Win32_UserProfile -ComputerName $c.Name -ErrorAction Stop |
            Where-Object { $_.LocalPath -like 'C:\Users\defaultuser*' }
    } catch {
        $skipped.Add($c.Name)
        continue
    }

    if ($profiles) {
        foreach ($p in $profiles) {
            [pscustomobject]($base + @{ Status='Affected'; Profile=$p.LocalPath; Loaded=$p.Loaded; LastUseTime=$p.LastUseTime })
        }
    } else {
        [pscustomobject]($base + @{ Status='Clean'; Profile=$null; Loaded=$null; LastUseTime=$null })
    }
}

$results | Export-Csv C:\Temp\defaultuser_audit_OU.csv -NoTypeInformation -Encoding UTF8
$skipped | Out-File C:\Temp\defaultuser_skipped.txt

# 3. Summaries
Write-Host "`nScanned: $(($results | Select-Object Computer -Unique).Count)   Skipped (unreachable): $($skipped.Count)"

Write-Host "`n--- Status overview ---"
$results | Select-Object Computer, Status -Unique | Group-Object Status | Select-Object Name, Count

Write-Host "`n--- Affected PCs per OU ---"
$results | Where-Object Status -eq 'Affected' | Select-Object Computer, OU -Unique |
    Group-Object OU | Sort-Object Count -Descending | Select-Object Name, Count

Write-Host "`n--- Profiles per affected PC ---"
$results | Where-Object Status -eq 'Affected' | Group-Object Computer |
    Sort-Object Count -Descending | Select-Object Name, Count