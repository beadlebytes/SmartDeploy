write-host ''
Write-Host '**************************************************************************************'
Write-Host '***                            Checking SonicWall                                  ***'
Write-Host '**************************************************************************************'
write-host ''

# Load required functions from the SmartDeployFunctions.ps1 script
# Update path to match your SmartDeploy installation
. "$PSScriptRoot\..\SmartDeployFunctions\SmartDeployFunctions.ps1"

# This function starts the microsoft app store and directs the user to SonicWall Mobile Connect
Function Install-SonicWall {
    param (
        [string]$LogFilePath,
        [string]$ConfigFile
    )
    if (Get-AppxPackage -Name sonicwall.mobileconnect) {
        write-host -ForegroundColor Cy 'SonicWall is already installed, moving on.'
        write-output 'SonicWall already installed' | out-file -FilePath $LogFilePath -Append
        Update-ConfigFile -FilePath $ConfigFile -SearchPattern "SonicWallInstalled" -ReplacementValue "True"
    } else {
        write-host ''
        write-host -ForegroundColor Cyan 'Opening the Microsoft Store.'
        write-host ''
        write-host -ForegroundColor Yellow 'NOTE: Click Install/Get/Upgrade for the SonicWall Mobile Connect App.'
        write-host -ForegroundColor Yellow 'Close the Microsoft Store after you have installed SonicWall.'
        write-host -ForegroundColor Yellow 'It may ask you to sign into a Microsoft Account when installing.'
        write-host -ForegroundColor Yellow 'You do not have to sign in to Microsoft to install.  Just close the prompt.'

        write-output 'Opening the Microsoft Store.' | out-file -FilePath $LogFilePath -Append
        Update-ConfigFile -FilePath $ConfigFile -SearchPattern "SonicWallInstalled" -ReplacementValue "False"
        Start-Sleep -s 5
        Start-Process ms-windows-store://pdp/?ProductId=9WZDNCRDSFKZ
        Wait-Process -Name WinStore.App
    }
    write-host -ForegroundColor Cyan 'Verifying if SonicWall was installed.'
    if (Get-AppxPackage -Name sonicwall.mobileconnect) {
        write-host -ForegroundColor Green 'SonicWall is installed.'
        write-output 'SonicWall has been installed.' | out-file -FilePath $LogFilePath -Append
        Update-ConfigFile -FilePath $ConfigFile -SearchPattern "SonicWallInstalled" -ReplacementValue "True"
        return $true
    } else {
        write-host -ForegroundColor Red 'SonicWall FAILED to install.'
        write-host -ForegroundColor Cyan 'Trying Again.'
        write-output 'SonicWall was not installed' | out-file -FilePath $LogFilePath -Append
        write-output 'Opening the Microsoft Store to try again' | out-file -FilePath $LogFilePath -Append
        Update-ConfigFile -FilePath $ConfigFile -SearchPattern "SonicWallInstalled" -ReplacementValue "False"
        Install-SonicWall -LogFilePath $LogFilePath -ConfigFile $ConfigFile
        return $false
    }
}


function Create-RemoteVPN {
    param (
        [string]$LogFilePath,
        [string]$VpnName = "RemoteVPN",
        [string]$ServerAddress = "vpn.example.com"
    )
    write-host ''
    write-host -ForegroundColor Cyan 'Setting up the VPN'
    Write-Output "Setting up VPN" | out-file -FilePath $LogFilePath -Append
    $SonicWallApp = Get-AppxPackage -Name sonicwall.mobileconnect
    $AppID = $SonicWallApp.PublisherId

    # Check if the VPN already exists
    try {
        write-host ''
        write-host -ForegroundColor Cyan 'Checking if VPN already exists'
        $existingVpn = Get-VpnConnection -Name $VpnName -ErrorAction SilentlyContinue
    } catch {
        $existingVpn = $null
    }

    if ($existingVpn) {
        write-host -ForegroundColor Cyan 'VPN already exists - skipping creation.'
        Write-Output "VPN '$VpnName' already exists. Skipping VPN creation." | out-file -FilePath $LogFilePath -Append
        return $true
    }

    $xml = "<MobileConnect><Port>4433</Port></MobileConnect>"
    $sourceXml = New-Object System.Xml.XmlDocument
    $sourceXml.LoadXml($xml)

    try {
        write-host ''
        write-host -ForegroundColor Cyan "Creating $VpnName VPN"
        $output = Add-VpnConnection -Name $VpnName -ServerAddress $ServerAddress -SplitTunneling $true -PlugInApplicationID "SonicWALL.MobileConnect_$AppID" -CustomConfiguration $sourceXml -ErrorAction Stop
        $output | out-file -FilePath $LogFilePath -Append
        return $true
    } catch {
        $errorMessage = $_.Exception.Message
        $errorMessage | out-file -FilePath $LogFilePath -Append
        write-host ''
        write-host -ForegroundColor red "$errorMessage"
        write-host -ForegroundColor red "You may have to try again"
        # Get-Date and Write-Output will be executed after the function returns
        Get-Date | out-file $LogFilePath -Append
        Write-Output "************** End Of Script **************" | out-file $LogFilePath -Append
        return $false
    }
}


function Install-SonicWallVPN {
    param (
        [string]$LogFilePath = "$PSScriptRoot\..\Logs\Install-SonicWall.log",
        [string]$ConfigFile = "$PSScriptRoot\..\Config\SmartDeploy.txt",
        [string]$VpnName = "RemoteVPN",
        [string]$ServerAddress = "vpn.example.com"
    )

    Write-Output "************** Start Of Script **************" | out-file $LogFilePath -Append
    Get-Date | out-file $LogFilePath -Append

    # Call the function to get the logged-in username
    $loggedInUser = Get-LoggedInUsername
    if ($loggedInUser -ne 'Administrator') {
        "Currently signed in as $loggedInUser - This is the wrong user to run this script. Please sign in as Administrator" | out-file $LogFilePath -Append
        # Take appropriate action when no user is signed in
        return
    }

    if (Install-SonicWall -LogFilePath $LogFilePath -ConfigFile $ConfigFile) {
        Write-Output "SonicWall installed successfully." | out-file $LogFilePath -Append
    } else {
        Write-Output "SonicWall installation failed. Please check the logs for details." | out-file $LogFilePath -Append
        return
    }

    if (Create-RemoteVPN -LogFilePath $LogFilePath -VpnName $VpnName -ServerAddress $ServerAddress) {
        Write-Output "$VpnName VPN created successfully." | out-file $LogFilePath -Append
    } else {
        Write-Output "Failed to create $VpnName VPN." | out-file $LogFilePath -Append
        exit
    }

    Get-Date | out-file $LogFilePath -Append
    Write-Output "Calling Connect-SonicWallVPN.ps1 Script" | out-file $LogFilePath -Append
    Write-Output "************** End Of Script **************" | out-file $LogFilePath -Append
}

# Call the function to run the script
# Update VPN name and server address to match your environment
Install-SonicWallVPN -VpnName "RemoteVPN" -ServerAddress "vpn.example.com"
# Update path to match your SmartDeploy installation
& "$PSScriptRoot\Connect-SonicWallVPN.ps1"