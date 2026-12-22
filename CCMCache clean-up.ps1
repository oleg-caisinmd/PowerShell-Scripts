Invoke-Command -ComputerName === -ScriptBlock {
# Total packages
$Total = (Get-ChildItem -Path "C:\Windows\CCMCache" -Directory).count
If ($Total -eq 0) {
   return "no packages to delete, cache is already clean"
}
## Initialize the CCM resource manager com object
[__comobject]$CCMComObject = New-Object -ComObject 'UIResource.UIResourceMgr'
## Get the CacheElementIDs to delete
$CacheInfo = $CCMComObject.GetCacheInfo().GetCacheElements()
## Remove cache items
ForEach ($CacheItem in $CacheInfo) {
    $null = $CCMComObject.GetCacheInfo().DeleteCacheElement([string]$($CacheItem.CacheElementID))
}
$LeftOvers = (Get-ChildItem -Path "C:\Windows\CCMCache" -Directory).count
If ($LeftOvers -eq 0) {
   return "Successfully removed all $Total packages"
} elseIf ($LeftOvers -eq $Total) {
   return "Failed to remove any of the $Total packages"
} else {
   return "Partly successful, $LeftOvers of $Total packages remain"
}
}