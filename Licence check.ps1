# Prompt for user input
$displayName = Read-Host "Enter the user's display name"

# Construct the filter for the user search
$filter = "displayName -eq '$displayName'"

# Search for the user in Active Directory
$user = Get-ADUser -Filter $filter -Property employeeType, extensionAttribute5

# Check if the user was found and output the employee type and extension attribute
if ($user) {
    Write-Output "Employee Type for ${displayName}: $($user.employeeType)"
    Write-Output "Extension Attribute 5 for ${displayName}: $($user.extensionAttribute5)"
} else {
    Write-Output "User ${displayName} not found in Active Directory."
}

# Prevent the script from closing automatically
Read-Host -Prompt "Press Enter to exit"