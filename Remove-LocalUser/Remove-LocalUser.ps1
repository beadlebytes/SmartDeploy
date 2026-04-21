# Load required functions from the SmartDeployFunctions.ps1 script
# Update path to match your SmartDeploy installation
. "$PSScriptRoot\..\SmartDeployFunctions\SmartDeployFunctions.ps1"

Start-Sleep -Seconds 180

$LogFilePath = "$PSScriptRoot\..\Logs\Remove-LocalAccounts.log"
$ConfigFile = "$PSScriptRoot\..\Config\SmartDeploy.txt"
$ErrorActionPreference = "Stop"

Write-Output "************** Start Of Script **************" | Out-File "$logFilePath" -Append
Get-Date | Out-File "$logFilePath" -Append

# Call the function to get the logged-in username
$loggedInUser = Get-LoggedInUsername
# We do not want to run this if logged in user is administrator
if ($loggedInUser -notlike '*Administrator') {
    "Currently logged in as $loggedInUser - Running Script" | Out-File $LogFilePath -Append
    "Currently logged in as $loggedInUser - Running Script"

    # Take appropriate action for the signed-in user
} else {
    "currently signed in as $loggedInUser - This is the wrong user to run this script.  Please sign in as your domain account" | Out-File $LogFilePath -Append
    "currently signed in as $loggedInUser - This is the wrong user to run this script.  Please sign in as your domain account"

    # Take appropriate action when no user is signed in
    Get-Date | Out-File "$logFilePath" -Append
    Write-Output "************** End Of Script **************" | Out-File "$logFilePath" -Append
    exit
}

# Get all local user accounts
Write-Output 'Checking List of Local Accounts before removing' | Out-File $LogFilePath -Append
$localAccounts = Get-LocalUser
$localAccounts | Out-File -FilePath $LogFilePath -Append

# Define the accounts to keep
$accountsToKeep = @(
    'Administrator',
    'DefaultAccount',
    'Guest',
    'ITHelpdesk',
    'WDAGUtilityAccount'
)

# Filter out non-administrator accounts
$accountsToRemove = $localAccounts | Where-Object { $_.Name -notin $accountsToKeep}
Write-Output "Need to remove the following accounts $accountsToRemove" | Out-File $LogFilePath -Append

# Remove non-administrator accounts
foreach ($account in $accountsToRemove) {
    Write-output "Removing account: $($account.Name)" | Out-File $LogFilePath -Append
    Remove-LocalUser -Name $account.Name -Confirm:$false
}
Update-ConfigFile -FilePath $ConfigFile -SearchPattern "RemovedLocalAccounts" -ReplacementValue "True"


Get-Date | Out-File "$logFilePath" -Append

Write-Output "Calling Remove-WindowsAutoLogin.ps1" | Out-File "$logFilePath" -Append
Write-Output "************** End Of Script **************" | Out-File "$logFilePath" -Append

# Update path to match your SmartDeploy installation
& "$PSScriptRoot\..\WindowsAutoLogin\Remove-WindowsAutologin.ps1"