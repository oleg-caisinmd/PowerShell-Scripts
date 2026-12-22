# Ask for username
$user = Read-Host "SCC254"

# Get user info from Active Directory
Get-ADUser -Identity $user -Properties PasswordLastSet |
Select-Object Name, SamAccountName, @{Name="PasswordLastSet";Expression={$_.PasswordLastSet}}
