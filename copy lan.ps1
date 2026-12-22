# --- Step 0: Set paths ---
$sourcePath = "---"
$tempPath   = "C:\Temp\Client"    # Temporary folder on VM
$destPath   = "C:\test\Client"    # Destination on --

# --- Step 1: Connect to -- using current user ---
$sessionDT = New-PSSession -ComputerName NB-STR392

# --- Step 2: Pull Client folder from to VM ---
Write-Host "Pulling Client folder..."
Copy-Item -Path $sourcePath -Destination $tempPath -Recurse -Force -FromSession $sessionDT

# --- Step 3: Connect to ---- using current user ---
$sessionNB = New-PSSession -ComputerName 

# --- Step 4: Push Client folder to --- ---
Write-Host "Pushing Client folder to ---..."
Copy-Item -Path $tempPath -Destination $destPath -Recurse -Force -ToSession $sessionNB

# --- Step 5: Cleanup sessions ---
Remove-PSSession $sessionDT
Remove-PSSession $sessionNB

Write-Host "Client folder successfully copied to ---- C:\test\Client"
