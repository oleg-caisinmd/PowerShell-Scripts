$emailExtensions = '*.pst', '*.ost', '*.eml'

# Get all user folders
$users = Get-ChildItem "C:\Users" -Directory | Where-Object {
    Test-Path "$($_.FullName)\AppData\Local\Microsoft\Outlook"
    
}

$results = @()

foreach ($user in $users) {
    $totalSize = 0

    # Paths to check
    $paths = @(
        "$($user.FullName)\AppData\Local\Microsoft\Outlook"
    )

    foreach ($path in $paths) {
        if (Test-Path $path) {
            $files = Get-ChildItem -Path $path -Recurse -Include $emailExtensions -ErrorAction SilentlyContinue -Force
            $totalSize += ($files | Measure-Object -Property Length -Sum).Sum
        }
    }

    if ($totalSize -gt 0) {
        $results += [pscustomobject]@{
            User = $user.Name
            TotalEmailSizeMB = [math]::Round($totalSize / 1MB, 2)
        }
    }
}

# Display all users with email sizes
$results | Sort-Object TotalEmailSizeMB -Descending | Format-Table -AutoSize
