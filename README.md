# SmartDeploy

## The Problem

Post-COVID, your company went fully remote. New hires would get a computer shipped to their house, but there was no easy way to:
- Reimage the machine remotely
- Join it to the domain without IT involvement
- Get the user logged in and ready to work
- Handle the orchestration of multiple steps over reboots

Expensive third-party solutions existed (MDT, Intune, etc.), but there was no budget. **The solution had to be free, reliable, and handle edge cases.**

---

## What SmartDeploy Does

A **zero-cost, multi-phase orchestration system** that transforms a bare Windows machine into a domain-joined, ready-to-work device—automatically.

### Key Features

✅ **Multi-phase orchestration** — Survives reboots by using scheduled tasks to hand off between phases  
✅ **Intelligent detection** — Checks if VPN is connected, domain is already joined, auto-login is enabled  
✅ **User state management** — Ensures only Administrator can run certain phases; verifies user login before proceeding  
✅ **Graceful error handling** — Logs everything; retries on failure; notifies on issues  
✅ **Pure PowerShell + Windows built-ins** — No third-party tools needed

---

## Architecture: How It Works

```
┌─────────────────────────────────────────────────────────────────────────┐
│                     PHASE 0: Setup & Preparation                        │
│                                                                          │
│  New computer arrives → Run Start-SmartDeployScripts.ps1               │
│  ✓ Creates folder structure                                             │
│  ✓ Creates registry entries for tracking                                │
│  ✓ Creates first scheduled task                                         │
└─────────────────────────────────────────────────────────────────────────┘
                                  ↓
┌─────────────────────────────────────────────────────────────────────────┐
│                  PHASE 1: VPN & Domain Join                             │
│                     (Runs as Administrator)                             │
│                                                                          │
│  Install-SonicWall.ps1 (VPN Client)                                    │
│  ├─ Installs SonicWall Mobile Connect from Microsoft Store              │
│  └─ Creates VPN connection                                              │
│                                  ↓                                       │
│  Connect-SonicWallVPN.ps1                                              │
│  └─ Connects to remote VPN (needed to reach domain controller)          │
│                                  ↓                                       │
│  Join-Domain.ps1                                                        │
│  └─ Joins computer to domain using stored credentials                   │
│                                  ↓                                       │
│  REBOOT (required by Windows)                                           │
│                                                                          │
│  Config tracks: JoinDomain, SonicWallInstalled, VPNConnected           │
└─────────────────────────────────────────────────────────────────────────┘
                                  ↓
┌─────────────────────────────────────────────────────────────────────────┐
│              PHASE 2: Auto-Login Setup                                  │
│            (Runs at logon; Admin signs back in)                        │
│                                                                          │
│  Enable-WindowsAutoLogin.ps1                                           │
│  └─ Configures Windows registry to auto-login the new domain user      │
│                                  ↓                                       │
│  REBOOT                                                                  │
│                                                                          │
│  Config tracks: WindowsAutoLogin = True                                │
└─────────────────────────────────────────────────────────────────────────┘
                                  ↓
┌─────────────────────────────────────────────────────────────────────────┐
│           PHASE 3: User Session & Cleanup                               │
│      (Runs as the NEW DOMAIN USER after first auto-login)              │
│                                                                          │
│  Invoke-SwitchUser.ps1                                                 │
│  ├─ Verifies user is logged in as domain account                       │
│  └─ Notifies user via message box they're about to log out              │
│                                  ↓                                       │
│  Remove-WindowsAutoLogin.ps1                                           │
│  └─ Removes the auto-login credentials (security best practice)        │
│                                  ↓                                       │
│  Remove-LocalAccounts.ps1                                              │
│  ├─ Removes default local accounts (Guest, test accounts, etc.)        │
│  └─ Keeps only: Administrator, DefaultAccount, ITHelpdesk              │
│                                  ↓                                       │
│  Remove-SmartDeploy.ps1                                                │
│  └─ Cleans up deployment scripts and logging                           │
│                                                                          │
│  Config tracks: All phases = True, scripts = Removed                   │
└─────────────────────────────────────────────────────────────────────────┘
                                  ↓
                        ✅ READY FOR USER
```

---

## What Makes This Production-Ready

### 1. **State Management Across Reboots**
The system uses a config file (`SmartDeploy.txt`) to track which phases have completed. Each script checks this before running, preventing:
- Duplicate operations (like trying to join domain twice)
- Out-of-order execution
- Partial failures leaving the system in a bad state

### 2. **Intelligent Phase Handoff**
Each phase creates a scheduled task for the NEXT phase. This handles:
- **Authentication context** — Some scripts must run as Admin, others as the new user
- **Timing** — Waiting for reboots to complete before proceeding
- **Dependencies** — VPN must connect before domain join can work

### 3. **Edge Case Handling**
```powershell
# Check if already joined to domain—skip if done
if ($Domain -eq $TargetDomain) {
    return  # Don't rejoin
}

# Verify VPN is connected before domain join attempt
Get-VPNConnectionStatus -VpnName 'RemoteVPN' -LogFilePath $LogFilePath

# Ensure only Administrator can run sensitive phases
if ($loggedInUser -ne 'Administrator') {
    exit  # Wrong user; don't proceed
}
```

### 4. **Team-Aware Logging**
Every phase logs to a dedicated file. This allows IT to:
- Debug issues without being on the machine
- Track deployment progress
- Know when something goes wrong and where

### 5. **Security Mindset**
- Auto-login credentials are removed after first login
- Local accounts are pruned (only keep necessary ones)
- All credential handling uses encrypted files, not hardcoded passwords
- VPN connection is validated before trusting domain controller

---

## Technical Highlights

| Feature | Why It Matters |
|---------|---------------|
| **PowerShell modules abstraction** | `SmartDeployFunctions.ps1` encapsulates complexity; each script calls clean functions |
| **Scheduled task orchestration** | Proves understanding of Windows task scheduler and state handoff patterns |
| **Credential management** | Uses AES encryption for stored credentials (not plain text) |
| **WMI/CIM queries** | Detects VM vs physical, checks domain membership, monitors processes |
| **Error handling** | Catches exceptions per phase; logs them; fails gracefully |
| **Zero third-party tools** | No MDT, Intune, or paid solutions—pure Windows + PowerShell |

---

## How to Use

### Prerequisites
- Target machine with Windows 10/11
- Administrator account with credentials stored in encrypted AES files
- Domain controller accessible (via VPN or on-network)

### Setup

1. **Update configuration for your environment:**
   ```powershell
   # In SmartDeploy/Config/SmartDeploy.txt
   JoinDomain = False
   RemoveLocalAccounts = False
   WindowsAutoLogin = False
   # ... etc
   ```

2. **Update domain and VPN details in scripts:**
   ```powershell
   # In SmartDeploy/Join-Domain/Join-Domain.ps1
   $TargetDomain = 'your.domain.local'
   $DomainController = 'dc01.your.domain.local'
   $vpnName = "YourVPNName"
   ```

3. **Set up credentials (AES encrypted):**
   ```powershell
   # Run this ONCE to generate your AES key and encrypted credentials
   & .\SmartDeploy\Create-AESKey\Create-AESKey.ps1
   & .\SmartDeploy\Create-AESKey\Create-AESSecureCredential.ps1
   ```

4. **Deliver to new hire:**
   - USB drive with `Start-SmartDeployScripts.ps1`
   - Or deploy via MDT/SCCM task sequence if you're using those for imaging

5. **Monitor progress:**
   - Check `SmartDeploy/Logs/` folder for execution details
   - Review `SmartDeploy.txt` config file for phase status

---

## Implementation Details

### State Management Across Reboots
The critical challenge: each phase must detect what's already completed and advance to the next step without repeating work.

**Solution**: Config file tracking
- `SmartDeploy.txt` records which phases completed
- Each script checks this file before running
- Registry entries also track state for validation
- Scheduled tasks created dynamically to trigger next phase

### Authentication Context Handling
Different phases require different privilege levels:
- Phase 0 & 1: Administrator context (can modify domain settings)
- Phase 2: Still Administrator (needs registry access)
- Phase 3: Domain user context (for user session initialization)

**Solution**: Scheduled tasks with explicit RunAs credentials, validated before execution

### Error Recovery
Failures should be visible, not silent:
- Try-catch blocks on every operation
- Detailed logging to `SmartDeploy/Logs/` folder
- IT can debug from logs without physical access
- Scripts fail explicitly rather than continuing with missing prerequisites

### Edge Cases Handled
- **Domain already joined**: Skip domain join, advance to next phase
- **VPN connection fails**: Retry with exponential backoff, log detailed error
- **Wrong user logged in**: Exit gracefully, log the issue
- **Scheduled task already exists**: Update the existing task rather than failing
- **Auto-login credentials compromised**: Removed immediately after use (Phase 3)

---

## Questions?

See `SmartDeployFunctions.ps1` for the function library, or check the individual script comments for detailed logic.
