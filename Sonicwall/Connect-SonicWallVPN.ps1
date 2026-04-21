write-host ''
Write-Host '**************************************************************************************'
Write-Host '***                            Connecting SonicWall                                ***'
Write-Host '**************************************************************************************'
write-host ''

# Load required functions from the SmartDeployFunctions.ps1 script
# Update path to match your SmartDeploy installation
. "$PSScriptRoot\..\SmartDeployFunctions\SmartDeployFunctions.ps1"

$LogFilePath = "$PSScriptRoot\..\Logs\Connect-SonicWallVPN.log"
$ConfigFile = "$PSScriptRoot\..\Config\SmartDeploy.txt"
$vpnName = "RemoteVPN"  # Update to your VPN name

Write-Output "************** Start Of Script **************" | out-file "$LogFilePath" -Append
Get-Date | out-file "$LogFilePath" -Append

# Call the function to get the logged-in username

$loggedInUser = Get-LoggedInUsername
if ($loggedInUser -ne 'Administrator') {
    "Currently signed in as $loggedInUser - This is the wrong user to run this script. Please sign in as Administrator" | out-file $LogFilePath -Append
    # Take appropriate action when no user is signed in
    exit
}




try {
    # Connect to the VPN
    $isConnected = Connect-VPN -VpnName $vpnName -LogFilePath $LogFilePath

    if ($isConnected) {
        Update-ConfigFile -FilePath $ConfigFile -SearchPattern "SonicWallVPNConnected" -ReplacementValue "True"
    } else {
        Update-ConfigFile -FilePath $ConfigFile -SearchPattern "SonicWallVPNConnected" -ReplacementValue "False"
    }
} catch {
    $errorMessage = $_.Exception.Message
    $errorMessage | out-file -FilePath $LogFilePath -Append
}



Get-Date | out-file "$logFilePath" -Append
Write-Output "Calling Join-Domain.ps1 Script" | out-file "$logFilePath" -Append
Write-Output "************** End Of Script **************" | out-file "$logFilePath" -Append

& C:\Scripts\SmartDeploy\Join-Domain\Join-Domain.ps1
