$User = "user"
$Groups = Get-Content "C:\Users\caotu\Desktop\script\groups.txt"

foreach ($Group in $Groups) {
    try {
        Add-ADGroupMember -Identity $Group -Members $User -ErrorAction Stop
        Write-Host "Added $User to $Group" -ForegroundColor Green
    }
    catch {
        Write-Warning "Failed to add $User to $Group : $_"
    }
}