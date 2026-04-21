<#
.SYNOPSIS
    Orchestrates multi-phase remote onboarding for domain-joined Windows machines.

.DESCRIPTION
    SmartDeploy is a zero-cost orchestration system that transforms a bare Windows machine
    into a domain-joined, ready-to-work device through automated multi-phase processes.

    This script initiates Phase 0 (Setup & Preparation), which:
    - Creates the SmartDeploy folder structure
    - Initializes configuration tracking
    - Schedules Phase 1 (VPN & Domain Join) to run after first reboot

    The system survives reboots by using scheduled tasks to hand off between phases.
    Each phase checks prerequisites and logs all activities for troubleshooting.

.NOTES
    Requires: Administrator privileges on Windows 10/11
    Permissions: Will create folders, registry entries, and scheduled tasks

    Execution Pattern:
    - Phase 0 (Setup): This script - creates infrastructure
    - Phase 1 (VPN+Domain): Automatic - runs after first reboot
    - Phase 2 (Auto-Login): Automatic - runs after second reboot
    - Phase 3 (User Session): Automatic - runs after third reboot

    Data Sensitivity: Script logs are stored locally. Contains no sensitive credentials
    in plaintext (uses AES encryption for stored password files).

.LINK
    SmartDeploy Documentation: README.md
    AES Credential Setup: Create-AESKey\Create-AESSecureCredential.ps1

.EXAMPLE
    .\Start-SmartDeployScripts.ps1
    Begins Phase 0 initialization of SmartDeploy orchestration.
#>

[CmdletBinding()]
param()

begin {
    Write-Output ""
    Write-Output "======================================="
    Write-Output "SmartDeploy Remote Onboarding System"
    Write-Output "======================================="
    Write-Output ""
    Write-Output "This script will guide you through domain join in phases:"
    Write-Output "1. VPN Connection & Domain Join"
    Write-Output "2. Auto-login Configuration"
    Write-Output "3. User Session Initialization"
    Write-Output ""
    Write-Output "Each phase requires one reboot. After each reboot, run this"
    Write-Output "script again—it will detect the completed phase and advance."
    Write-Output ""
    Write-Output "At the login screen after domain join, use your domain username."
    Write-Output ""
}

process {
    Write-Output "Press ENTER to continue or CTRL+C to cancel..."
    Read-Host

    # Phase 0: Create SmartDeploy infrastructure and schedule Phase 1
    Write-Output ""
    Write-Output "Initializing SmartDeploy Phase 0 (Setup)..."

    try {
        & "$PSScriptRoot\..\Create-SmartDeployPaths\Create-SmartDeployPaths.ps1"
        & "$PSScriptRoot\..\Create-ScheduledTasks\Create-ScheduledTasks.ps1"
        & "$PSScriptRoot\..\WindowsAutoLogin\Enable-WindowsAutoLogin.ps1"

        Write-Output ""
        Write-Output "✓ Phase 0 complete. Scheduled tasks created for Phase 1."
        Write-Output "  Next step: Reboot this computer."
    }
    catch {
        Write-Error "Phase 0 initialization failed: $_"
        exit 1
    }
}

end {
    Write-Output ""
}