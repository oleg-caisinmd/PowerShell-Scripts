Invoke-Command -ComputerName === -ScriptBlock {
    Get-CimInstance -Namespace root\ccm\clientSDK -ClassName CCM_Application |
        Where-Object {$_.Name -like "RBA*"} |
        Select-Object Name, Id, Revision, InstallState
}
