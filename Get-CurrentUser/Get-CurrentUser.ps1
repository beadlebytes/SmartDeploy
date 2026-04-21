Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;

public class UserSessionUtils
{
    [DllImport("Wtsapi32.dll")]
    public static extern bool WTSQuerySessionInformation(IntPtr hServer, int sessionId, WTS_INFO_CLASS wtsInfoClass, out IntPtr pBuffer, out int bytesReturned);

    [DllImport("Wtsapi32.dll")]
    public static extern void WTSFreeMemory(IntPtr pMemory);

    public enum WTS_INFO_CLASS
    {
        WTSUserName = 5,
        WTSDomainName = 7
    }

    public static string GetLoggedInUsername()
    {
        IntPtr buffer;
        int bytesReturned;
        string username = null;

        if (WTSQuerySessionInformation(IntPtr.Zero, -1, WTS_INFO_CLASS.WTSUserName, out buffer, out bytesReturned))
        {
            username = Marshal.PtrToStringAnsi(buffer);
            WTSFreeMemory(buffer);
        }

        return username;
    }
}
'@

function GetLoggedInUsername {
    [UserSessionUtils]::GetLoggedInUsername()
}

# Attempt to redefine the type and suppress any errors
try {
    Add-Type -TypeDefinition ''
} catch {
    # Ignore any errors that occur during redefinition
}
################################################################################################################

# Call the function to get the logged-in username
$loggedInUser = GetLoggedInUsername
if ($loggedInUser -eq 'Administrator') {
    "Currently logged in as $loggedInUser - Running Script" | Out-File $LogFilePath -Append
    # Take appropriate action for the signed-in user
} else {
    "currently signed in as $loggedInUser - This is the wrong user to run this script.  Please sign in as Administrator" | Out-File $LogFilePath -Append
    # Take appropriate action when no user is signed in
    exit
}