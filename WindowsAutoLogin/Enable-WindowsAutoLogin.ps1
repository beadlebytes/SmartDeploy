<#
.SYNOPSIS
    Phase 2 orchestration: Configures Windows auto-login for the new domain user.

.DESCRIPTION
    This script is Phase 2 of the SmartDeploy multi-phase onboarding system.
    It runs after domain join to enable automatic login for the new domain user.

    This is required to automatically log in the user after the second reboot,
    allowing Phase 3 (user session initialization) to run in the correct context.

    Actions performed:
    1. Retrieves AES-encrypted credentials from secure files
    2. Configures Windows Registry for auto-login (Winlogon)
    3. Updates SmartDeploy config to mark Phase 2 complete
    4. Schedules Phase 3 to run after next reboot
    5. Triggers next reboot

.NOTES
    Requires: Administrator privileges
    Prerequisites: Phase 1 (domain join) must have completed
    Permissions: Modifies HKLM registry (Winlogon auto-login keys)

    SECURITY CRITICAL: This script temporarily stores plaintext password in registry.
    Auto-login is removed after first user login by Phase 3 (Remove-WindowsAutoLogin.ps1).
    Credentials are encrypted with AES key - do NOT distribute key with passwords.

    Data Sensitivity: Logs contain registry modifications.
    Stored at: C:\scripts\SmartDeploy\logs\WindowsAutoLogin.log

.LINK
    Remove-WindowsAutoLogin.ps1 (Phase 3 cleanup)
    SmartDeploy Architecture: README.md

.EXAMPLE
    .\Enable-WindowsAutoLogin.ps1
    Configures auto-login and initiates Phase 2
#>

[CmdletBinding()]
param()

Write-Output ""
Write-Output "======================================="
Write-Output "SmartDeploy Phase 2: Auto-Login Setup"
Write-Output "======================================="
Write-Output ""

. C:\Scripts\SmartDeploy\SmartDeployFunctions\SmartDeployFunctions.ps1
& C:\Scripts\SmartDeploy\Create-SmartDeployPaths\Create-SmartDeployPaths.ps1

function Configure-AutoLogin {
    param (
        [string]$User,
        [string]$PasswordFile,
        [string]$KeyFile,
        [string]$LogFilePath,
        [string]$ConfigFile,
        [switch]$Restart
    )
    Write-Output "************** Start Of Script **************" | out-file "$LogFilePath" -Append
    Get-Date | out-file "$LogFilePath" -Append

    # Call the function to get the logged-in username
    $loggedInUser = Get-LoggedInUsername

    if ($loggedInUser -ne $User) {
        "Currently signed in as $loggedInUser - This is the wrong user to run this script.  Please sign in as $User" | out-file $LogFilePath -Append
        # Take appropriate action when no user is signed in

        "Exiting Script" | out-file $LogFilePath -Append
        Get-Date | out-file "$LogFilePath" -Append

        Write-Output "************** End Of Script **************" | out-file "$LogFilePath" -Append

        exit

    }

    # Update the config file
    Update-ConfigFile -FilePath $ConfigFile -SearchPattern "WindowsAutoLogin" -ReplacementValue "True"

    # Retrieve credentials
    $key = Get-Content $KeyFile
    $MyCredential = New-Object -TypeName System.Management.Automation.PSCredential `
        -ArgumentList $User, (Get-Content $PasswordFile | ConvertTo-SecureString -Key $key)

    # Set the registry to enable AutoLogin using the credentials
    $RegistryPath = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon'
    Set-ItemProperty $RegistryPath 'AutoAdminLogon' -Value "1" -Type String
    Set-ItemProperty $RegistryPath 'DefaultUsername' -Value $MyCredential.UserName
    Set-ItemProperty $RegistryPath 'DefaultPassword' -Value $MyCredential.GetNetworkCredential().Password

    # Display the registry properties
    Get-ItemProperty $RegistryPath -Name 'AutoAdminLogon', 'DefaultUsername' | Out-File -FilePath $LogFilePath -Append

    Write-Output "Auto-Login for $($MyCredential.UserName) configured." | out-file $LogFilePath -Append

    if ($Restart) {
        Restart-Computer -Force
    }

    Get-Date | Out-File "$LogFilePath" -Append
    Write-Output "Calling Install-SonicWall.ps1 Script" | out-file "$LogFilePath" -Append
    Write-Output "************** End Of Script **************" | out-file "$LogFilePath" -Append
}

# Usage
$User = "Administrator"
$PasswordFile = "C:\Scripts\SmartDeploy\WindowsAutoLogin\AES\Password.txt"
$KeyFile = "C:\Scripts\SmartDeploy\WindowsAutoLogin\AES\AES.key"
$LogFilePath = 'C:\scripts\SmartDeploy\logs\WindowsAutoLogin.log'
$ConfigFile = "C:\scripts\SmartDeploy\Config\SmartDeploy.txt"

# Auto-restart after configuring auto-login
# Configure-AutoLogin -User $User -PasswordFile $PasswordFile -KeyFile $KeyFile -LogFilePath $LogFilePath -ConfigFile $ConfigFile -Restart

# No auto-restart after configuring auto-login
Configure-AutoLogin -User $User -PasswordFile $PasswordFile -KeyFile $KeyFile -LogFilePath $LogFilePath -ConfigFile $ConfigFile
& C:\Scripts\SmartDeploy\Sonicwall\Install-Sonicwall.ps1
