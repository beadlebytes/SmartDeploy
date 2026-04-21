. C:\Scripts\SmartDeploy\SmartDeployFunctions\SmartDeployFunctions.ps1

$LogFilePath = 'C:\scripts\SmartDeploy\logs\Remove-Scripts.log'
$ConfigFile = 'C:\Scripts\SmartDeploy\Config\SmartDeploy.txt'


Write-Output "************** Start Of Script **************" | Out-File "$logFilePath" -Append
Get-Date | Out-File "$logFilePath" -Append


# Remove SmartDeploy Scripts

Remove-Item -Path "C:\Scripts\SmartDeploy\*" -Force -Exclude *.log, *.txt -Recurse -Confirm:$false
Write-Output "Removing SmartDeploy Scripts" | Out-File "$logFilePath" -Append
Update-ConfigFile -FilePath $ConfigFile -SearchPattern "ScriptsRemoved" -ReplacementValue "True"

# Shutdown
shutdown.exe /r /t 15 /c 'This computer will reboot in 15 seconds to clean up scripts.'
Write-Output "Rebooting Computer" | Out-File "$logFilePath" -Append
Update-ConfigFile -FilePath $ConfigFile -SearchPattern "RestartComputer" -ReplacementValue "True"

#Remove Sonicwall
Get-AppxPackage -Name Sonicwall.mobileconnect | Remove-AppxPackage

#Remove VPN
Remove-VpnConnection slc1 -Force

#Remove batch file on desktop
remove-item C:\Users\Administrator\runme.cmd -Force

# Remove Scheduled Tasks
start-sleep -Seconds 5
$null = schtasks.exe /delete /TN 'Join Domain' /f 2>$null
Update-ConfigFile -FilePath $ConfigFile -SearchPattern "JoinDomain" -ReplacementValue "Removed"
Write-Output "Removed Join Domain Scheduled Task" | Out-File "$logFilePath" -Append

$null = schtasks.exe /delete /TN 'Remove Local Accounts' /f 2>$null
Update-ConfigFile -FilePath $ConfigFile -SearchPattern "RemoveLocalAccounts" -ReplacementValue "Removed"
Write-Output "Removed Remove Local Accounts Scheduled Task" | Out-File "$logFilePath" -Append


Get-Date | Out-File "$logFilePath" -Append
Write-Output "************** End Of Script **************" | Out-File "$logFilePath" -Append