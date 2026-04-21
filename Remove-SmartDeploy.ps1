$SmartDeployApp = Get-WmiObject -Class Win32_Product | Where-Object {$_.name -eq "SmartDeploy Client"}
$SmartDeployApp.Uninstall()

$SmartDeployService = Get-WmiObject -Class Win32_Service -Filter "Name='SmartDeploy'"
$SmartDeployService.delete()

Get-ChildItem C:\windows\SysWOW64 -Filter smartdeploy* | Remove-Item
Get-ChildItem 'C:\Program Files' -Filter smartdeploy* | Remove-Item -Force -Recurse -Confirm:$false