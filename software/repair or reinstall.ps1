Invoke-Command -ComputerName === -ScriptBlock {
    $app = Get-CimInstance -Namespace root\ccm\ClientSDK -ClassName CCM_Application |
           Where-Object {$_.Name -like "*Microsoft Teams*"} | Select-Object -First 1

    if ($app -and $app.IsRepairSupported) {
        Invoke-CimMethod -InputObject $app -MethodName Repair
        Write-Output "Repair triggered."
    } else {
        # No Repair → trigger Application Deployment Evaluation (will reinstall if needed)
        Invoke-WmiMethod -Namespace root\ccm -Class SMS_Client `
            -Name TriggerSchedule -ArgumentList "{00000000-0000-0000-0000-000000000121}"
        Write-Output "Reinstall triggered via Application Deployment Evaluation."
    }
}
