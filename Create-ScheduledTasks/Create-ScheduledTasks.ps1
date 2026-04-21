. C:\Scripts\SmartDeploy\SmartDeployFunctions\SmartDeployFunctions.ps1

$LogFilePath = 'C:\scripts\SmartDeploy\logs\Create-ScheduledTasks.log'
$ConfigFile = 'C:\Scripts\SmartDeploy\Config\SmartDeploy.txt'

$User = "$ENV:ComputerName\Administrator"
$PasswordFile = "C:\Scripts\SmartDeploy\WindowsAutoLogin\AES\Password.txt"
$KeyFile = "C:\Scripts\SmartDeploy\WindowsAutoLogin\AES\AES.key"

    $key = Get-Content $KeyFile
    $MyCredential = New-Object -TypeName System.Management.Automation.PSCredential `
        -ArgumentList $User, (Get-Content $PasswordFile | ConvertTo-SecureString -Key $key)

<#
Temp turned off this part cause we will run this manually for now
Create-ScheduledTask -TaskName "Join Domain" `
    -Action "powershell.exe -ExecutionPolicy Bypass -File 'C:\Scripts\SmartDeploy\WindowsAutoLogin\Enable-WindowsAutoLogin.ps1'" `
    -LogFilePath $LogFilePath `
    -ConfigFile $ConfigFile `
    -RunAsUser "$env:computername\Administrator" `
    -RunAsPassword $MyCredential.GetNetworkCredential().Password
#>

Create-ScheduledTask -TaskName "Remove Local Accounts" `
    -Action "powershell.exe -ExecutionPolicy Bypass -File 'C:\Scripts\SmartDeploy\Remove-LocalUser\Remove-LocalUser.ps1'" `
    -LogFilePath $LogFilePath `
    -ConfigFile $ConfigFile

<#
Create-ScheduledTask -TaskName "Start VPN Stuff" `
    -Action "powershell.exe -ExecutionPolicy Bypass -File 'C:\Scripts\SmartDeploy\WindowsAutoLogin\Enable-WindowsAutoLogin.ps1'" `
    -LogFilePath $LogFilePath `
    -ConfigFile $ConfigFile
    #>
