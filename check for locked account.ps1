param (
    [Parameter(Mandatory = $true)]
    [string]$username
)

Import-Module ActiveDirectory

try {
    $user = Get-ADUser -Identity $username -Properties LockedOut

    if ($user.LockedOut) {
        Write-Host "User '$username' is LOCKED OUT." -ForegroundColor Red
    } else {
        Write-Host "User '$username' is NOT locked out." -ForegroundColor Green
    }
}
catch {
    Write-Host "User '$username' not found or an error occurred: $_" -ForegroundColor Yellow
}
