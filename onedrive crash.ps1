# Check-OneDriveCrash.ps1
# Finds recent OneDrive.exe crash events (Event ID 1000/1001) around boot time
Invoke-Command -ComputerName === -ScriptBlock {
$minutesBack = 15  # adjust if needed
$logName = 'Application'
$filter = @"
<QueryList>
  <Query Id="0" Path="$logName">
    <Select Path="$logName">
      *[System[Provider[@Name='Application Error'] and (EventID=1000 or EventID=1001)]
      and TimeCreated[timediff(@SystemTime) &lt;= $($minutesBack * 60000)]]
      and *[EventData[Data and (Data='OneDrive.exe' or Data='onedrive.exe')]]
    </Select>
  </Query>
</QueryList>
"@

$events = Get-WinEvent -FilterXml $filter -ErrorAction SilentlyContinue

if (-not $events) {
    Write-Host "No OneDrive crash events found in the last $minutesBack minutes."
    exit 0
}

foreach ($e in $events) {
    $xml = [xml]$e.ToXml()
    $data = $xml.Event.EventData.Data
    $faultApp = ($data | Where-Object {$_.Name -eq 'Param1'}).'#text'
    $faultMod = ($data | Where-Object {$_.Name -eq 'Param2'}).'#text'
    $exCode = ($data | Where-Object {$_.Name -eq 'Param4'}).'#text'

    [PSCustomObject]@{
        TimeCreated   = $e.TimeCreated
        EventID       = $e.Id
        FaultingApp   = $faultApp
        FaultingModule= $faultMod
        ExceptionCode = $exCode
        Message       = $e.Message
    } | Format-List
}
}