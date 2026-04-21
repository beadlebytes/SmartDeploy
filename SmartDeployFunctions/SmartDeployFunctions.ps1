function Update-ConfigFile {
    param (
        [string]$FilePath,
        [string]$SearchPattern,
        [string]$ReplacementValue
    )

    # Read the contents of the config file
    $content = Get-Content -Path $FilePath

    # Check if the config setting already exists
    $existingLine = $content | Select-String -Pattern "$SearchPattern\s*=\s*.*"

    if ($existingLine) {
        # Replace the entire line with the new value
        $content = $content -replace [regex]::Escape($existingLine.Line), "$SearchPattern = $ReplacementValue"
        Write-Output "Config setting '$SearchPattern' updated with '$ReplacementValue'." | out-file -FilePath $LogFilePath -Append
    }
    else {
        # Add the pattern and value if it doesn't exist
        $content += "`n$SearchPattern = $ReplacementValue"
        Write-Output "Config setting '$SearchPattern' added with value '$ReplacementValue'." | out-file -FilePath $LogFilePath -Append
    }

    # Remove any blank lines from the content
    $content = $content | Where-Object { $_.Trim() -ne "" }

    # Write the modified content back to the file
    $content | Set-Content -Path $FilePath
}

#############################################################################################################################

function Create-ScheduledTask {
    param (
        [string]$TaskName,
        [string]$Action,
        [string]$LogFilePath,
        [string]$ConfigFile,
        [string]$RunAsUser = "SYSTEM",
        [string]$RunAsPassword
    )

    # Delete the task if it already exists
    $null = schtasks.exe /delete /TN $TaskName /f 2>$null

    # Create the new task with "Logon Trigger" and "Run with highest privileges" options
    $taskResult = if ($RunAsUser -and $RunAsPassword) {
        schtasks.exe /Create /TN $TaskName /TR "$Action" /SC ONLOGON /RU $RunAsUser /RP $RunAsPassword /RL HIGHEST /F 2>$null
    } else {
        schtasks.exe /Create /TN $TaskName /TR "$Action" /SC ONLOGON /RU "SYSTEM" /RL HIGHEST /F 2>$null
    }

    # Clean up the task name for config file update
    $TaskNameTrimmed = $TaskName.Replace(' ','')

    # Check if the task creation was successful
    if ($null -ne $taskResult) {
        Write-Output "Scheduled task '$TaskName' created successfully." | out-file -FilePath $LogFilePath -Append
        Update-ConfigFile -FilePath $ConfigFile -SearchPattern "$TaskNameTrimmed" -ReplacementValue "True"
    } else {
        Write-Output "Failed to create the scheduled task." | out-file -FilePath $LogFilePath -Append
        Update-ConfigFile -FilePath $ConfigFile -SearchPattern "$TaskNameTrimmed" -ReplacementValue "False"
    }

    # Check if the task exists
    $taskExists = schtasks.exe /query /TN $TaskName 2>$null | Select-String -Pattern "Folder:"
    if ($taskExists) {
        Write-Output "The scheduled task '$TaskName' exists." | out-file -FilePath $LogFilePath -Append
    } else {
        Write-Output "The scheduled task '$TaskName' does not exist." | out-file -FilePath $LogFilePath -Append
    }
}



#############################################################################################################################

function Get-LoggedInUsername {
    $explorerProcesses = Get-WmiObject -Class Win32_Process -Filter "Name='explorer.exe'"
    $usernames = @()

    foreach ($process in $explorerProcesses) {
        $owner = $process.GetOwner()
        $usernames += $owner.User
    }

    return $usernames
}

#############################################################################################################################

function Connect-VPN {
    param (
        [string]$VpnName,
        [string]$LogFilePath = "$PSScriptRoot\..\Logs\Connect-VPN.log"
    )

    # Define the path for the encrypted password and key files
    # Update these paths to match your deployment structure
    $PasswordFile = "$PSScriptRoot\..\VPN\AES\Password.txt"
    $KeyFile = "$PSScriptRoot\..\VPN\AES\AES.key"

    # Make a PSCredential object containing the username and secure password
    # Update this username to match your VPN service account
    $User = "VPNServiceAccount"
    $key = Get-Content $KeyFile
    $MyCredential = New-Object -TypeName System.Management.Automation.PSCredential `
        -ArgumentList $User, (Get-Content $PasswordFile | ConvertTo-SecureString -Key $key)

    # Check if the VPN is connected
    write-host -ForegroundColor Cyan 'Checking VPN Connection Status'
    $vpn = Get-VpnConnection -Name $VpnName

    if ($vpn.ConnectionStatus -eq "Disconnected") {
        # Connect to VPN using credentials and capture the output
        write-host -ForegroundColor Cyan 'VPN is disconnected - Please Wait, We will try again....'
        $rasdialOutput = & rasdial "$VpnName" $MyCredential.UserName $MyCredential.GetNetworkCredential().Password 2>&1

        # Check the output for any error messages
        if ($rasdialOutput -match "error") {
            write-host -ForegroundColor Red 'Failed to connect to VPN'
            $errorMessage = "Failed to connect to VPN. Error message: $rasdialOutput"
            Write-Warning $errorMessage
            Write-Debug $LogFilePath
            $errorMessage | out-file -FilePath $LogFilePath -Append
            $rasdialOutput | out-file -FilePath $LogFilePath -Append  # Capture rasdial output in the log
            return $false
        }
    }
    elseif ($vpn.ConnectionStatus -eq "Connecting") {
        write-host -ForegroundColor Cyan 'VPN Status - Connecting'
        write-host -ForegroundColor Cyan 'Please wait for the connection to complete.'
        Write-Warning "VPN is still connecting. Please wait for the connection to complete."
        Start-Sleep -Seconds 10
    }
    elseif ($vpn.ConnectionStatus -eq "Connected") {
        write-host -ForegroundColor Cyan 'VPN Status - Connected'
        Write-Output "VPN connection is already established." | out-file -FilePath $LogFilePath -Append
        $vpn | out-file -FilePath $LogFilePath -Append
        return $true
    }
    else {
        Write-Output "VPN connection '$VpnName' not found." | out-file -FilePath $LogFilePath -Append
        write-host -ForegroundColor Red 'VPN Status - Not Found'
        return $false
    }

    # Wait for the VPN connection to establish
    Start-Sleep -Seconds 15

    # Check the VPN connection status again
    $vpn = Get-VpnConnection -Name $VpnName

    if ($vpn.ConnectionStatus -eq "Connected") {
        write-host -ForegroundColor Gree 'VPN Connected Successfully'
        Write-Output "Connected to VPN successfully." | out-file -FilePath $LogFilePath -Append
        $vpn | out-file -FilePath $LogFilePath -Append
        return $true
    }
    else {
        #Write-Warning "Failed to connect to VPN."
        Update-ConfigFile -FilePath $ConfigFile -SearchPattern "SonicWallVPNConnected" -ReplacementValue "False"
        return $false
    }
}

#############################################################################################################################

function Get-VPNConnectionStatus {
    param (
        [Parameter(Mandatory = $true)]
        [string]$VpnName,
        [string]$LogFilePath,
        [int]$ConnectionAttempts = 0
    )

    # Check the connection attempts count
    if ($ConnectionAttempts -ge 5) {
        Write-Output "Failed to connect to VPN after multiple attempts." | out-file -FilePath $LogFilePath -Append
        Update-ConfigFile -FilePath $ConfigFile -SearchPattern "SonicWallVPNConnected" -ReplacementValue "False"
        Write-Output "Rebooting the computer..." | out-file -FilePath $LogFilePath -Append
        shutdown.exe /r /t 15 /c 'There was an issue connecting to the VPN. Please reboot.'
        return
    }

    # Get the VPN connection status
    $vpn = Get-VpnConnection -Name $VpnName

    # Output the connection status
    if ($vpn) {
        Write-Output "VPN Connection Name: $($vpn.Name)" | out-file -FilePath $LogFilePath -Append
        Write-Output "Connection Status: $($vpn.ConnectionStatus)" | out-file -FilePath $LogFilePath -Append

        if ($vpn.ConnectionStatus -eq "Disconnected") {
            Write-Output "VPN connection is disconnected. Attempting to connect (Attempt $($ConnectionAttempts + 1))..." | out-file -FilePath $LogFilePath -Append
            Update-ConfigFile -FilePath $ConfigFile -SearchPattern "SonicWallVPNConnected" -ReplacementValue "False"

            # Call the script or function to connect the VPN
            Connect-VPN -VpnName $VpnName -LogFilePath $LogFilePath

            # Wait for the VPN connection to establish
            Start-Sleep -Seconds 15

            # Recursive call to check the connection status again
            Get-VPNConnectionStatus -VpnName $VpnName -LogFilePath $LogFilePath -ConnectionAttempts ($ConnectionAttempts + 1)
        }
        elseif ($vpn.ConnectionStatus -eq "Connected") {
            Write-Output "VPN connection is now connected." | out-file -FilePath $LogFilePath -Append
            Update-ConfigFile -FilePath $ConfigFile -SearchPattern "SonicWallVPNConnected" -ReplacementValue "True"

            # Return the status
            return "Connected"
        }
        elseif ($vpn.ConnectionStatus -eq "Connecting") {
            Write-Output "VPN connection is still in progress. Waiting..." | out-file -FilePath $LogFilePath -Append
            Update-ConfigFile -FilePath $ConfigFile -SearchPattern "SonicWallVPNConnected" -ReplacementValue "False"

            # Wait for the VPN connection to establish
            Start-Sleep -Seconds 30

            # Recursive call to check the connection status again
            Get-VPNConnectionStatus -VpnName $VpnName -LogFilePath $LogFilePath -ConnectionAttempts ($ConnectionAttempts + 1)
        }
    }
    else {
        Write-Output "VPN connection '$VpnName' not found." | out-file -FilePath $LogFilePath -Append
        Update-ConfigFile -FilePath $ConfigFile -SearchPattern "SonicWallVPNConnected" -ReplacementValue "False"

        # Return the status
        return "NotFound"
    }
}
#############################################################################################################################

function Switch-User {
    param (
        [string]$LogFilePath,
        [switch]$DisableTsdiscon,
        [int]$WaitTime
    )

    # Get the VPN connection status
    $vpn = Get-VpnConnection -Name $VpnName

    if ($vpn.ConnectionStatus -eq "Connected") {
        Write-Output "VPN connection is now connected." | out-file -FilePath $LogFilePath -Append
        Update-ConfigFile -FilePath $ConfigFile -SearchPattern "SonicWallVPNConnected" -ReplacementValue "True"

        # Log the status to the specified log file
        "VPN connection is now connected." | out-file -FilePath $LogFilePath -Append

        # Display a message to warn users
        Start-Process -FilePath "msg" -ArgumentList "*", "VPN Connected: Logging out to 'Welcome Screen'.  Please sign in with your domain account.  If it fails please reboot." | Out-Null
        "Sent message to all users on the PC the VPN is connected, be ready to sign in as your domain account" | out-file -FilePath $LogFilePath -Append

        Update-ConfigFile -FilePath $ConfigFile -SearchPattern "SwitchUserRan" -ReplacementValue "True"

        # Pause the script for 15 seconds
        Start-Sleep -Seconds $WaitTime

        # Run the command 'tsdiscon' if -DisableTsdiscon switch is not used
        if (-not $DisableTsdiscon) {
            "Switching User to Windows Welcome Screen" | out-file -FilePath $LogFilePath -Append
            Invoke-Expression "tsdiscon console" | Out-Null
        }
    }
    else {
        Write-Output "Failed to connect to VPN." | out-file -FilePath $LogFilePath -Append

        # Log the failure to the specified log file
        "Can not Switch User - Failed to connect to VPN." | out-file -FilePath $LogFilePath -Append

        Update-ConfigFile -FilePath $ConfigFile -SearchPattern "SwitchUserRan" -ReplacementValue "False"

        # Retry connecting to VPN
        Get-VPNConnectionStatus -VpnName $VpnName -LogFilePath $LogFilePath -ConnectionAttempts 1
    }
}
#############################################################################################################################

function Join-Domain {
    [CmdletBinding()]
    Param()

    # Import credentials from file
    # Update these values to match your environment
    $User = "DomainJoinAccount"
    $PasswordFile = "$PSScriptRoot\..\Join-Domain\AES\Password.txt"
    $KeyFile = "$PSScriptRoot\..\Join-Domain\AES\AES.key"
    $Key = Get-Content $KeyFile

    $MyCredential = New-Object -TypeName System.Management.Automation.PSCredential `
        -ArgumentList $User, (Get-Content $PasswordFile | ConvertTo-SecureString -Key $Key)

    # Update these to your target domain and domain controller
    $TargetDomain = 'example.local'
    $DomainController = 'dc01.example.local'

    "Attempting to add computer $env:COMPUTERNAME to $TargetDomain" | out-file $LogFilePath -Append

    "MAKE SURE YOU ARE CONNECTED TO THE NETWORK OR VPN" | out-file $LogFilePath -Append

    # Add the computer to the domain
    Add-Computer -DomainName $TargetDomain -Credential $MyCredential -Server $DomainController -Verbose -Force

    # Check the domain again, and if it's the target domain, reboot the computer
    "Checking if joined to $TargetDomain" | out-file $LogFilePath -Append
    $Domain = (Get-CimInstance Win32_ComputerSystem).Domain
    if ($Domain -eq $TargetDomain) {
        Write-Host -ForegroundColor Green 'Joining domain was successful.'
        Write-Host -ForegroundColor Cyan 'Need to reboot.'

        "Joining $TargetDomain has been successful" | out-file $LogFilePath -Append
        'This computer will restart in 15 seconds to apply changes' | out-file $LogFilePath -Append

        Update-ConfigFile -FilePath $ConfigFile -SearchPattern "DomainJoined" -ReplacementValue "True"
        Start-Sleep -Seconds 5
        shutdown.exe /r /t 15 /c 'This computer will reboot in 15 seconds to apply changes'
    }
    else {
        "Failed to join $TargetDomain" | out-file $LogFilePath -Append
        'Check VPN connection and errors' | out-file $LogFilePath -Append
        Update-ConfigFile -FilePath $ConfigFile -SearchPattern "DomainJoined" -ReplacementValue "False"
    }
}
