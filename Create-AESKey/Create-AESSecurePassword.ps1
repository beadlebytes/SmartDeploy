[CmdletBinding()]
#Content
Param(
  [Parameter(Mandatory = $true)]
  $Password,
  [Parameter(Mandatory = $False)]
  $FilePath = (Get-Location),
  $KeyPath = (Get-Location)

)

$KeyFile = "$KeyPath\AES.key"
$PasswordFile = "$FilePath\Password.txt"
$Key = Get-Content $KeyFile
$Password = "$Password" | ConvertTo-SecureString -AsPlainText -Force
$Password | ConvertFrom-SecureString -key $Key | Out-File $PasswordFile