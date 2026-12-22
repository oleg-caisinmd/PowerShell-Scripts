
# Reset Software Center Policy 
Invoke-Command -ComputerName === -ScriptBlock{
Invoke-WmiMethod -Namespace root\ccm -Class SMS_Client -Name ResetPolicy -ArgumentList "1"}

#Stuck Installations

#Invoke-Command -ComputerName === -ScriptBlock{
#$c=(gwmi -Namespace root\ccm\SoftMgmtAgent -Class CCM_TSExecutionRequest -Filter "State = 'Completed' And CompletionState = 'Failure'"); if ($c) {$c.Delete(); Restart-Service ccmexec -force} }

#These are Configuration Manager (SCCM) content downloads. The client's Data Transfer Service creates the CCMDTS Job BITS jobs. This snapshot alone doesn't show a fault.
#bitsadmin /list /allusers 

