<#
.SYNOPSIS
    Phase 2.5 orchestration: Initiates domain user login before Phase 3 cleanup.

.DESCRIPTION
    This script runs as Administrator and switches to the new domain user.
    It is called by Enable-WindowsAutoLogin.ps1 after auto-login is configured.

    This handoff is necessary because Phase 3 (cleanup and user session setup)
    must run in the context of the NEW DOMAIN USER, not Administrator.

.NOTES
    Requires: Administrator privileges, VPN connected
    Permissions: Uses Switch-User to initiate logoff and domain user login

.LINK
    Enable-WindowsAutoLogin.ps1 (Phase 2)
    Remove-WindowsAutoLogin.ps1 (Phase 3 - runs as domain user)

.EXAMPLE
    .\Invoke-SwitchUser.ps1
    Switches session from Administrator to new domain user
#>

[CmdletBinding()]
param()

Write-Output ""
Write-Output "======================================="
Write-Output "SmartDeploy Phase 2.5: User Context Switch"
Write-Output "======================================="
Write-Output ""

# Load required functions from the SmartDeployFunctions.ps1 script
# Update path to match your SmartDeploy installation
. "$PSScriptRoot\..\SmartDeployFunctions\SmartDeployFunctions.ps1"

# Set the log file path
$LogFilePath = "$PSScriptRoot\..\Logs\Invoke-SwitchUser.log"
$ConfigFile = "$PSScriptRoot\..\Config\SmartDeploy.txt"

# Call the function with a VPN name parameter and log file path
Write-Output "************** Start Of Script **************" | out-file "$logFilePath" -Append
Get-Date | out-file "$logFilePath" -Append

# Call the function to get the logged-in username
$loggedInUser = Get-LoggedInUsername
if ($loggedInUser -eq 'Administrator') {
    "Currently logged in as $loggedInUser - Running Script" | out-file $LogFilePath -Append
    # Take appropriate action for the signed-in user
} else {
    "Currently signed in as $loggedInUser - This is the wrong user to run this script. Please sign in as Administrator" | out-file $LogFilePath -Append
    # Take appropriate action when no user is signed in
    exit
}

# Get the VPN connection status
$VpnName = "RemoteVPN"  # Update to your VPN name
$vpnStatus = Get-VPNConnectionStatus -VpnName $VpnName -LogFilePath $LogFilePath

if ($vpnStatus -eq "Connected") {
    # Call the function to perform the switch-user action
    Switch-User -LogFilePath $LogFilePath -WaitTime 15
}
elseif ($vpnStatus -eq "NotFound") {
    Write-Output "VPN connection '$VpnName' not found. Cannot proceed with switch-user action." | out-file -FilePath $LogFilePath -Append
}
else {
    Write-Output "VPN connection '$VpnName' is not in the 'Connected' state. Cannot proceed with switch-user action." | out-file -FilePath $LogFilePath -Append
}

Get-Date | out-file "$logFilePath" -Append
Write-Output "************** End Of Script **************" | out-file "$logFilePath" -Append

# Need to set up a cleanup script after signing in as the domain user, but verify they aren't signed in as the local administrator account. We don't want to wipe our scripts if signed in as admin"
