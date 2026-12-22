$emailExtensions = '*.pst', '*.ost', '*.eml'

$users = Get-ChildItem "C:\Users" -Directory | Where-Object {
    Test-Path "$($_.FullName)\AppData\Local\Microsoft\Outlook"
}

foreach ($user in $users) {
    $paths = @(
        "$($user.FullName)\AppData\Local\Microsoft\Outlook"
    )

    foreach ($path in $paths) {
        if (Test-Path $path) {
            $files = Get-ChildItem -Path $path -Recurse -Include $emailExtensions -Force -ErrorAction SilentlyContinue
            foreach ($file in $files) {
                try {
                    Remove-Item -Path $file.FullName -Force -ErrorAction Stop
                    Write-Output "Deleted: $($file.FullName)"
                } catch {
                    Write-Warning "Failed to delete: $($file.FullName) - $_"
                }
            }
        }
    }
}
