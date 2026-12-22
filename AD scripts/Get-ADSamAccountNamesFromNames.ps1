$names = Get-Content -Path "C:\Users\"

$results = foreach ($line in $names) {
    $first, $last = $line -split '\s+', 2
    $user = Get-ADUser -Filter "GivenName -eq '$first' -and Surname -eq '$last'" -Properties SamAccountName

    if ($user) {
        [PSCustomObject]@{
            FirstName      = $first
            LastName       = $last
            SamAccountName = $user.SamAccountName
        }
    } else {
        [PSCustomObject]@{
            FirstName      = $first
            LastName       = $last
            SamAccountName = "NOT FOUND"
        }
    }
}

$results | Format-Table -AutoSize
