# Load required functions from the SmartDeployFunctions.ps1 script
# Update path to match your SmartDeploy installation
. "$PSScriptRoot\..\SmartDeployFunctions\SmartDeployFunctions.ps1"

# Set up a delay before it runs.  Seeing issues where user is signed in after invoke-user and this script still sees the user as administrator.
# My thought is maybe with a delay it will register that another user is also signed in.


$LogFilePath = "$PSScriptRoot\..\Logs\WindowsAutoLogin.log"
$ConfigFile = "$PSScriptRoot\..\Config\SmartDeploy.txt"

Write-Output "************** Start Of Script **************" | Out-File "$logFilePath" -Append
Get-Date | Out-File "$logFilePath" -Append

# Call the function to get the logged-in username
$loggedInUser = Get-LoggedInUsername
# We do not want to run this if logged in user is administrator
if ($loggedInUser -ne 'Administrator') {
    "Currently logged in as $loggedInUser - Running Script" | Out-File $LogFilePath -Append
    # Take appropriate action for the signed-in user
} else {
    "currently signed in as $loggedInUser - This is the wrong user to run this script.  Please sign in as your domain account" | Out-File $LogFilePath -Append
    # Take appropriate action when no user is signed in
    Get-Date | Out-File "$logFilePath" -Append
    Write-Output "************** End Of Script **************" | Out-File "$logFilePath" -Append
    exit
}


Write-Output "Removing AutoLogin Settings" | Out-File "$logFilePath" -Append

$RegistryPath = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon'
Set-ItemProperty $RegistryPath 'AutoAdminLogon' -Value "0" -Type String
Set-ItemProperty $RegistryPath 'DefaultUsername' -Value "" -type String
Set-ItemProperty $RegistryPath 'DefaultPassword' -Value "" -type String

Get-ItemProperty $RegistryPath -Name 'AutoAdminLogon' | Tee-Object -FilePath $LogFilePath -Append
Get-ItemProperty $RegistryPath -Name 'DefaultUsername' | Tee-Object -FilePath $LogFilePath -Append
Get-ItemProperty $RegistryPath -Name 'DefaultPassword' | Tee-Object -FilePath $LogFilePath -Append

"Auto-Login removed. Please restart computer." | out-file -FilePath $LogFilePath -Append

Update-ConfigFile -FilePath $ConfigFile -SearchPattern "WindowsAutoLogin" -ReplacementValue "False"

# Display a message to warn users
Start-Process -FilePath "msg" -ArgumentList "*", "The computer needs to reboot to apply settings." | Out-Null
Start-Sleep -Seconds 5
"Sent message to all users on the PC the computer needs to reboot" | Out-File -FilePath $LogFilePath -Append

Get-Date | Out-File "$logFilePath" -Append
Write-Output "************** End Of Script **************" | Out-File "$logFilePath" -Append

# Update path to match your SmartDeploy installation
& "$PSScriptRoot\..\Remove-Scripts\Remove-Scripts.ps1"