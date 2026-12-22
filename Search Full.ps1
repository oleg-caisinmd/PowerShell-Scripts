$searchTerm = Read-Host "Enter search string (login or display name)"

# --- Search user ---
$userSearcher = New-Object DirectoryServices.DirectorySearcher
$userSearcher.SearchRoot = [ADSI]"LDAP://OU=Users"
$userSearcher.Filter = "(&(objectClass=user)(|(sAMAccountName=*${searchTerm}*)(displayName=*${searchTerm}*)))"
$userResults = $userSearcher.FindAll()

if ($userResults.Count -eq 0) {
    Write-Host "`n===== USER INFO ====="
    Write-Host "No users found matching the search string."
} else {
    $userProperties = @(
        "cn", "sn", "c", "l", "title", "telephoneNumber", "displayName",
        "memberOf", "department", "sAMAccountName", "manager", "mobile",
        "extensionAttribute5", "employeeType"
    )
    foreach ($result in $userResults) {
        Write-Host "`n============================== USER =============================="
        $user = $result.GetDirectoryEntry()
        foreach ($prop in $userProperties) {
            $value = $user.Properties[$prop]
            if ($value.Count -gt 0) {
                foreach ($val in $value) {
                    Write-Host "$prop = $val"
                }
            } else {
                Write-Host "$prop = "
            }
        }
    }
}

# --- Search PC Description ---
$computerSearcher = New-Object DirectoryServices.DirectorySearcher
$computerSearcher.SearchRoot = [ADSI]"LDAP://OU=Computers"
$computerSearcher.Filter = "(&(objectClass=computer)(description=*${searchTerm}*))"
$computerResults = $computerSearcher.FindAll()

if ($computerResults.Count -eq 0) {
    Write-Host "`n===== COMPUTER INFO ====="
    Write-Host "No computers found matching the description."
} else {
    $computerProperties = @(
        "cn", "name", "description", "operatingSystem", "operatingSystemVersion",
        "distinguishedName", "lastLogonTimestamp", "whenCreated", "whenChanged", "memberOf"
    )
    foreach ($result in $computerResults) {
        Write-Host "`n============================ COMPUTER ============================"
        $computer = $result.GetDirectoryEntry()
        foreach ($prop in $computerProperties) {
            $value = $computer.Properties[$prop]
            if ($value.Count -gt 0) {
                foreach ($val in $value) {
                    Write-Host "$prop = $val"
                }
            } else {
                Write-Host "$prop = " | format-table
            }
        }
    }
}