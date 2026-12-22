# Get all user profiles
$users = Get-ChildItem "C:\Users" | Where-Object {
    Test-Path "$($_.FullName)\Downloads"
}

# Loop through each user and calculate Downloads folder size
foreach ($user in $users) {
    $downloadsPath = "$($user.FullName)\Downloads"
    $size = Get-ChildItem -Path $downloadsPath -Recurse -Force -ErrorAction SilentlyContinue | 
        Measure-Object -Property Length -Sum

    $sizeGB = [math]::Round($size.Sum / 1GB, 2)
    
    Write-Output "User: $($user.Name), Downloads Size: $sizeGB GB"
}
