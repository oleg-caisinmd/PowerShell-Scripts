Invoke-Command -ComputerName === -ScriptBlock {
    Invoke-CimMethod -Namespace root\ccm\clientSDK -ClassName CCM_Application -MethodName Repair -Arguments @{
        Id       = "ScopeId_"
        Revision = "1"
    }
}
