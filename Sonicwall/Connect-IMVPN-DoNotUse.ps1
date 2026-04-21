# ARCHIVED - Do not use. Use the Connect-SonicWallVPN.ps1 function instead
# This script requires credentials to be stored securely via environment variables or credential files
$vpnName = "RemoteVPN"  # Update to your VPN name
    $vpn = Get-VpnConnection -Name $vpnName;
    if($vpn.ConnectionStatus -eq "Disconnected"){
    # Use credentials from secure storage, not hardcoded
    # Example: $cred = Get-Credential; rasdial "$vpnName" $cred.UserName $cred.GetNetworkCredential().Password
    # For production use, retrieve credentials from encrypted files or credential manager
    rasdial "$vpnName" "$env:VPN_USERNAME" "$env:VPN_PASSWORD"
    }