<#
.SYNOPSIS
    Creates the directory structure required for SmartDeploy orchestration.

.DESCRIPTION
    This script is called by Phase 0 (Start-SmartDeployScripts.ps1) to initialize
    the folder structure and configuration files needed for multi-phase onboarding.

    Directories created:
    - C:\scripts\SmartDeploy\           (main directory)
    - C:\scripts\SmartDeploy\Logs\      (execution logs)
    - C:\scripts\SmartDeploy\Config\    (configuration tracking)

    The main directory is marked as Hidden to keep the system clean.

.NOTES
    Requires: Administrator privileges
    Side Effects: Creates hidden directory at C:\scripts\SmartDeploy

.LINK
    Start-SmartDeployScripts.ps1 (Phase 0 orchestration)

.EXAMPLE
    .\Create-SmartDeployPaths.ps1
    Initializes SmartDeploy folder structure
#>

[CmdletBinding()]
param()

$scriptsPath = "C:\scripts\SmartDeploy"
$logsPath = Join-Path -Path $scriptsPath -ChildPath "Logs"
$ConfigPath = Join-Path -Path $scriptsPath -ChildPath "Config"

$ErrorActionPreference = "SilentlyContinue"

Write-Verbose "Creating SmartDeploy directory structure at: $scriptsPath"

try {
    # Create the scripts directory if it doesn't exist
    $null = New-Item -Path $scriptsPath -ItemType Directory -Force -ErrorAction SilentlyContinue
    Write-Verbose "Created/verified: $scriptsPath"

    # Create the logs directory if it doesn't exist
    $null = New-Item -Path $logsPath -ItemType Directory -Force -ErrorAction SilentlyContinue
    Write-Verbose "Created/verified: $logsPath"

    # Create the config directory if it doesn't exist
    $null = New-Item -Path $ConfigPath -ItemType Directory -Force -ErrorAction SilentlyContinue
    Write-Verbose "Created/verified: $ConfigPath"

    # Create the SmartDeploy.txt config file if it doesn't exist
    $null = New-Item -Path $ConfigPath -ItemType File -Name 'SmartDeploy.txt' -ErrorAction SilentlyContinue
    Write-Verbose "Created/verified: $ConfigPath\SmartDeploy.txt"

    # Set the Hidden attribute for the smartdeploy directory (keeps system clean)
    Get-Item -Path $scriptsPath | ForEach-Object {
        $_.Attributes = $_.Attributes -bor [System.IO.FileAttributes]::Hidden
    }

    Write-Output "✓ SmartDeploy directory structure initialized successfully"
}
catch {
    Write-Error "Failed to create SmartDeploy directory structure: $_"
    exit 1
}
