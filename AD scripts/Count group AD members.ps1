# Define the group name
$groupName = "VCL_License_M365_Project_Plan3"

# Get the group object
$group = Get-ADGroup -Filter { Name -eq $groupName }

# Get the number of members in the group
$memberCount = (Get-ADGroupMember -Identity $group).Count

# Output the result
Write-Output "The group '$groupName' has $memberCount members."