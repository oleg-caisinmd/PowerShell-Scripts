Invoke-Command -ComputerName "===" -ScriptBlock {

$path = "=="

if (Test-Path $path) {
    Rename-Item $path "=="
} else {
    Write-Host "Folderul nu există"
}
}