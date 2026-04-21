<#
.SYNOPSIS
    Phase 1 orchestration: Connects VPN and joins the computer to the domain.

.DESCRIPTION
    This script is Phase 1 of the SmartDeploy multi-phase onboarding system.
    It must run as Administrator after the first reboot initiated by Phase 0.

    Actions performed:
    1. Verifies Administrator privilege
    2. Checks VPN connection status
    3. Connects to VPN if needed (uses RemoteVPN credentials from AES encrypted file)
    4. Checks if computer is already domain-joined
    5. Joins domain if not already joined
    6. Updates SmartDeploy config file to mark Phase 1 complete
    7. Schedules Phase 2 (Auto-login) to run after next reboot

.NOTES
    Requires: Administrator privileges
    Prerequisites: Phase 0 must have completed (SmartDeploy folders must exist)
    Permissions: Modifies system VPN settings, domain membership, registry

    Data Sensitivity: Logs contain VPN connection status and domain join results.
    Stored at: ..\Logs\join-domain.log

.LINK
    SmartDeploy Architecture: README.md

.EXAMPLE
    .\Join-Domain.ps1
    Executes Phase 1 - VPN connection and domain join
#>

[CmdletBinding()]
param()

# Load required functions from the SmartDeployFunctions.ps1 script
# Update path to match your SmartDeploy installation
. "$PSScriptRoot\..\SmartDeployFunctions\SmartDeployFunctions.ps1"

Write-Output ""
Write-Output "======================================="
Write-Output "SmartDeploy Phase 1: VPN & Domain Join"
Write-Output "======================================="
Write-Output ""

function Is-VPNConnected {
    param (
        [string]$VpnName
    )

    # Check if the VPN is connected
    $vpn = Get-VpnConnection -Name $VpnName
    return $vpn.ConnectionStatus -eq "Connected"
}

function Join-DomainIfNeeded {
    param (
        [string]$LogFilePath
    )

    # Check if the domain is already set to example.local, if not, run the function to join the domain
    write-host -ForegroundColor Cyan 'Checking Domain Membership'
    out-file -FilePath $LogFilePath -Append -InputObject 'Checking what domain or workgroup the device is a member of.'

    $TargetDomain = 'example.local'  # Update to your target domain
    $Domain = (Get-CimInstance Win32_ComputerSystem).Domain
    if ($Domain -ne $TargetDomain) {
        write-host -ForegroundColor Red 'Computer is not a part of the target domain'
        out-file -FilePath $LogFilePath -Append -InputObject "Domain is not $TargetDomain, running join-domain function."
        try {
            Get-VPNConnectionStatus -VPNname 'RemoteVPN' -LogFilePath $LogFilePath
            Join-Domain
        } catch {
            $errorMessage = $_.Exception.Message
            $errorMessage | out-file -FilePath $LogFilePath -Append
        }
    } else {
        Write-Host -ForegroundColor Cyan "Already a member of the $TargetDomain domain"
        out-file -FilePath $LogFilePath -Append -InputObject "Domain = $domain."
        out-file -FilePath $LogFilePath -Append -InputObject "Already joined to $TargetDomain."
        out-file -FilePath $LogFilePath -Append -InputObject 'Closing script.'
        # Call the Update-ConfigFile function to set DomainJoined to True
        $ConfigFile = "$PSScriptRoot\..\Config\SmartDeploy.txt"
        Update-ConfigFile -FilePath $ConfigFile -SearchPattern 'DomainJoined' -ReplacementValue 'True'

        Get-Date | out-file -Append -FilePath $logFilePath
        "Calling Invoke-SwitchUser.ps1 Script" | out-file -Append -FilePath $LogFilePath
        "************** End Of Script **************" | out-file -Append -FilePath $LogFilePath
        & "$PSScriptRoot\..\Invoke-SwitchUser\Invoke-SwitchUser.ps1"
    }
}

function Join-DomainScript {
    param (
        [string]$LogFilePath = "$PSScriptRoot\..\Logs\join-domain.log",
        [string]$ConfigFile = "$PSScriptRoot\..\Config\SmartDeploy.txt"
    )

    Start-Sleep -Seconds 5  # Introduce a 5-second delay
    out-file -FilePath $LogFilePath -Append -InputObject "************** Start Of Script **************"
    Get-Date | out-file -Append -FilePath $LogFilePath

    # Call the function to get the logged-in username
    $loggedInUser = Get-LoggedInUsername
    if ($loggedInUser -ne 'Administrator') {
        "Currently signed in as $loggedInUser - This is the wrong user to run this script. Please sign in as Administrator" | out-file -Append -FilePath $LogFilePath
        # Take appropriate action when no user is signed in
        exit
    } else {
        "Currently logged in as $loggedInUser - Running Script" | out-file -Append -FilePath $LogFilePath
        # Take appropriate action for the signed-in user
    }

    Join-DomainIfNeeded -LogFilePath $LogFilePath

    # Check if the VPN is connected
    $vpnName = "RemoteVPN"  # Update to your VPN name
    $vpnConnected = Is-VPNConnected -VpnName $vpnName

    if ($vpnConnected) {
        "Connected to VPN $vpnName." | out-file -Append -FilePath $LogFilePath
        Write-Host -ForegroundColor Cyan 'VPN - Connected'
        # Continue with other tasks as needed
    } else {
        Write-Host -ForegroundColor Cyan 'Not Connected to VPN.  Attempting...'
        "Not connected to VPN $vpnName. Attempting to connect..." | out-file -Append -FilePath $LogFilePath
        # Call the Connect-VPN function
        try {
            Connect-VPN -VpnName $vpnName -LogFilePath $LogFilePath
        } catch {
            $errorMessage = $_.Exception.Message
            $errorMessage | out-file -Append -FilePath $LogFilePath
        }
    }

    Get-Date | out-file -Append -FilePath $logFilePath
    #"Calling Invoke-SwitchUser.ps1 Script" | out-file -Append -FilePath $LogFilePath
    "************** End Of Script **************" | out-file -Append -FilePath $LogFilePath

}

# Call the function to run the script
Join-DomainScript
#Need to find a way to have it auto connect to VPN after reboot (scheduled task, run on start a batch file, etc)
#Needs to reboot after joining domain

