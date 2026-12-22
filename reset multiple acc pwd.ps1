
$Users = @("===")  
$NewPassword = "Pa$$w0rd!" | ConvertTo-SecureString -AsPlainText -Force 

foreach ($User in $Users) {
    try {
        Set-ADAccountPassword -Identity $User -NewPassword $NewPassword -Reset

        Set-ADUser -Identity $User -ChangePasswordAtLogon $true #$false

        Write-Host "Password reset successful for $User" -ForegroundColor Green
    }
    catch {
        Write-Host "Failed to reset password for $User. Error: $_" -ForegroundColor Red
    }
}
