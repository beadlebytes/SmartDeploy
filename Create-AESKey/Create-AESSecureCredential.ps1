[CmdletBinding()]
#Content
Param(
  [Parameter(Mandatory = $TRUE)]
  $User,
  $PasswordFileDirectory = (Get-location),
  $KeyFileDirectory = (Get-Location)
)

$PasswordFile = "$PasswordFileDirectory\Password.txt"
$KeyFile = "$KeyFileDirectory\AES.key"
$key = Get-Content $KeyFile
$MyCredential = New-Object -TypeName System.Management.Automation.PSCredential `
 -ArgumentList $User, (Get-Content $PasswordFile | ConvertTo-SecureString -Key $key)
$MyCredential