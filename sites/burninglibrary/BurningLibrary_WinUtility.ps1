<#
.SYNOPSIS
    Burning Library WinUtility — A Windows System Tuning & Setup Framework
.DESCRIPTION
    Invoke via: irm https://yourdomain.com/bl | iex
    Inspired by the spirit of questioning what we build and who pays for it.
    This utility provides safe, documented Windows tweaks, software curation,
    and system diagnostics. Every action is logged and reversible where possible.
.NOTES
    Version: 1.0.0
    Author: The Burning Library
    Requires: PowerShell 5.1+ (7.x preferred), Admin elevation for system tweaks
#>

[CmdletBinding()]
param(
    [switch]$Silent,
    [string]$ConfigPath = $null
)

# ─── Error Handling ─────────────────────────────────────────────────────────
$ErrorActionPreference = "Stop"
$ProgressPreference = "Continue"

# ─── Branding ───────────────────────────────────────────────────────────────
$BL_Version = "1.0.0"
$BL_Repo = "https://github.com/yourname/burninglibrary-winutil"

function Show-AsciiArt {
    $art = @"
    ╔══════════════════════════════════════════════════════════════════╗
    ║                                                                  ║
    ║     ██████╗ ██╗   ██╗██████╗ ███╗   ██╗██╗███╗   ██╗ ██████╗    ║
    ║     ██╔══██╗██║   ██║██╔══██╗████╗  ██║██║████╗  ██║██╔════╝    ║
    ║     ██████╔╝██║   ██║██████╔╝██╔██╗ ██║██║██╔██╗ ██║██║  ███╗   ║
    ║     ██╔══██╗██║   ██║██╔══██╗██║╚██╗██║██║██║╚██╗██║██║   ██║   ║
    ║     ██████╔╝╚██████╔╝██║  ██║██║ ╚████║██║██║ ╚████║╚██████╔╝   ║
    ║     ╚═════╝  ╚═════╝ ╚═╝  ╚═╝╚═╝  ╚═══╝╚═╝╚═╝  ╚═══╝ ╚═════╝    ║
    ║                                                                  ║
    ║              L I B R A R Y   W I N U T I L I T Y               ║
    ║                                                                  ║
    ║         "The only sin is to stop asking."                        ║
    ║                                                                  ║
    ╚══════════════════════════════════════════════════════════════════╝
"@
    Write-Host $art -ForegroundColor DarkYellow
    Write-Host "    Version $BL_Version  |  $BL_Repo" -ForegroundColor DarkGray
    Write-Host ""
}

# ─── Elevation Check ────────────────────────────────────────────────────────
function Test-Admin {
    $currentPrincipal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
    return $currentPrincipal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Request-Elevation {
    if (-not (Test-Admin)) {
        Write-Host "[!] The Burning Library requires elevation to modify system settings." -ForegroundColor Red
        Write-Host "    Relaunching as Administrator..." -ForegroundColor Yellow
        Start-Process powershell.exe -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`"" -Verb RunAs
        exit
    }
}

# ─── Logging ────────────────────────────────────────────────────────────────
$LogDir = "$env:TEMP\BurningLibrary"
if (-not (Test-Path $LogDir)) { New-Item -ItemType Directory -Path $LogDir -Force | Out-Null }
$LogFile = "$LogDir\burninglibrary_$(Get-Date -Format 'yyyyMMdd_HHmmss').log"

function Write-BLLog {
    param([string]$Message, [string]$Level = "INFO")
    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $entry = "[$timestamp] [$Level] $Message"
    Add-Content -Path $LogFile -Value $entry
    switch ($Level) {
        "ERROR" { Write-Host $entry -ForegroundColor Red }
        "WARN"  { Write-Host $entry -ForegroundColor Yellow }
        "SUCCESS" { Write-Host $entry -ForegroundColor Green }
        default { Write-Host $entry -ForegroundColor Gray }
    }
}

# ─── Registry Helpers ───────────────────────────────────────────────────────
function Set-BLRegistryValue {
    param(
        [string]$Path,
        [string]$Name,
        [object]$Value,
        [string]$Type = "DWord"
    )
    try {
        if (-not (Test-Path $Path)) {
            New-Item -Path $Path -Force | Out-Null
            Write-BLLog "Created registry path: $Path"
        }
        Set-ItemProperty -Path $Path -Name $Name -Value $Value -Type $Type -Force
        Write-BLLog "Set $Path\$Name = $Value ($Type)" "SUCCESS"
    }
    catch {
        Write-BLLog "Failed to set $Path\$Name : $_" "ERROR"
    }
}

function Remove-BLRegistryValue {
    param([string]$Path, [string]$Name)
    try {
        if (Test-Path "$Path\$Name") {
            Remove-ItemProperty -Path $Path -Name $Name -Force
            Write-BLLog "Removed $Path\$Name" "SUCCESS"
        }
    }
    catch {
        Write-BLLog "Failed to remove $Path\$Name : $_" "ERROR"
    }
}

# ─── Menu System ────────────────────────────────────────────────────────────
function Show-MainMenu {
    Clear-Host
    Show-AsciiArt
    Write-Host "    MAIN HALL — Select a chamber to enter:" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "    [1]  System Tweaks        — Privacy, telemetry, performance" -ForegroundColor White
    Write-Host "    [2]  Software Curator     — Install essential applications" -ForegroundColor White
    Write-Host "    [3]  Diagnostics          — System health and inventory" -ForegroundColor White
    Write-Host "    [4]  The Ledger           — View change log and undo" -ForegroundColor White
    Write-Host "    [5]  About               — Philosophy and credits" -ForegroundColor White
    Write-Host "    [Q]  Exit                — Close the Library" -ForegroundColor DarkGray
    Write-Host ""
}

# ─── Tweaks Menu ────────────────────────────────────────────────────────────
function Show-TweaksMenu {
    Clear-Host
    Show-AsciiArt
    Write-Host "    CHAMBER OF TWEAKS — Modify the architecture:" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "    [1]  Disable Telemetry & Data Collection" -ForegroundColor White
    Write-Host "    [2]  Disable Cortana & Web Search in Start" -ForegroundColor White
    Write-Host "    [3]  Enable Dark Mode System-Wide" -ForegroundColor White
    Write-Host "    [4]  Disable Startup Delay for Apps" -ForegroundColor White
    Write-Host "    [5]  Show File Extensions & Hidden Files" -ForegroundColor White
    Write-Host "    [6]  Disable Sticky Keys Prompt" -ForegroundColor White
    Write-Host "    [7]  Restore All Defaults (Undo tweaks)" -ForegroundColor Yellow
    Write-Host "    [B]  Back to Main Hall" -ForegroundColor DarkGray
    Write-Host ""
}

function Invoke-Tweak {
    param([int]$Choice)
    switch ($Choice) {
        1 {
            Write-BLLog "Applying: Disable Telemetry" "WARN"
            Set-BLRegistryValue "HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection" "AllowTelemetry" 0
            Set-BLRegistryValue "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\DataCollection" "AllowTelemetry" 0
            # Disable DiagTrack service
            Stop-Service DiagTrack -Force -ErrorAction SilentlyContinue
            Set-Service DiagTrack -StartupType Disabled -ErrorAction SilentlyContinue
            Write-BLLog "Telemetry disabled. DiagTrack service stopped." "SUCCESS"
        }
        2 {
            Write-BLLog "Applying: Disable Cortana & Web Search" "WARN"
            Set-BLRegistryValue "HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search" "AllowCortana" 0
            Set-BLRegistryValue "HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search" "DisableWebSearch" 1
            Set-BLRegistryValue "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Search" "BingSearchEnabled" 0
            Write-BLLog "Cortana and web search disabled." "SUCCESS"
        }
        3 {
            Write-BLLog "Applying: Enable Dark Mode" "INFO"
            Set-BLRegistryValue "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Themes\Personalize" "AppsUseLightTheme" 0
            Set-BLRegistryValue "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Themes\Personalize" "SystemUsesLightTheme" 0
            Write-BLLog "Dark mode enabled. Logoff/logon may be required." "SUCCESS"
        }
        4 {
            Write-BLLog "Applying: Disable Startup Delay" "INFO"
            Set-BLRegistryValue "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Serialize" "StartupDelayInMSec" 0
            Write-BLLog "Startup delay reduced." "SUCCESS"
        }
        5 {
            Write-BLLog "Applying: Show File Extensions & Hidden Files" "INFO"
            Set-BLRegistryValue "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced" "HideFileExt" 0
            Set-BLRegistryValue "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced" "Hidden" 1
            Stop-Process -Name explorer -Force -ErrorAction SilentlyContinue
            Start-Process explorer
            Write-BLLog "File extensions and hidden files now visible." "SUCCESS"
        }
        6 {
            Write-BLLog "Applying: Disable Sticky Keys Prompt" "INFO"
            Set-BLRegistryValue "HKCU:\Control Panel\Accessibility\StickyKeys" "Flags" "506"
            Write-BLLog "Sticky Keys prompt disabled." "SUCCESS"
        }
        7 {
            Write-BLLog "Restoring defaults..." "WARN"
            Remove-BLRegistryValue "HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection" "AllowTelemetry"
            Remove-BLRegistryValue "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\DataCollection" "AllowTelemetry"
            Set-Service DiagTrack -StartupType Automatic -ErrorAction SilentlyContinue
            Remove-BLRegistryValue "HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search" "AllowCortana"
            Remove-BLRegistryValue "HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search" "DisableWebSearch"
            Remove-BLRegistryValue "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Search" "BingSearchEnabled"
            Set-BLRegistryValue "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Themes\Personalize" "AppsUseLightTheme" 1
            Set-BLRegistryValue "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Themes\Personalize" "SystemUsesLightTheme" 1
            Remove-BLRegistryValue "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Serialize" "StartupDelayInMSec"
            Set-BLRegistryValue "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced" "HideFileExt" 1
            Set-BLRegistryValue "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced" "Hidden" 2
            Set-BLRegistryValue "HKCU:\Control Panel\Accessibility\StickyKeys" "Flags" "510"
            Stop-Process -Name explorer -Force -ErrorAction SilentlyContinue
            Start-Process explorer
            Write-BLLog "All tweaks restored to Windows defaults." "SUCCESS"
        }
        default {
            Write-BLLog "Unknown tweak selection: $Choice" "ERROR"
        }
    }
    Write-Host ""
    Write-Host "    Press any key to continue..." -ForegroundColor DarkGray
    $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
}

# ─── Software Curator ───────────────────────────────────────────────────────
function Show-SoftwareMenu {
    Clear-Host
    Show-AsciiArt
    Write-Host "    THE CURATOR — Select artifacts to install:" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "    [1]  Browsers        — Firefox, Brave" -ForegroundColor White
    Write-Host "    [2]  Media           — VLC, OBS Studio" -ForegroundColor White
    Write-Host "    [3]  Utilities       — 7-Zip, PowerToys, Terminal" -ForegroundColor White
    Write-Host "    [4]  Dev Tools       — Git, VS Code, Python" -ForegroundColor White
    Write-Host "    [5]  Communication   — Discord, Signal" -ForegroundColor White
    Write-Host "    [B]  Back to Main Hall" -ForegroundColor DarkGray
    Write-Host ""
}

function Install-SoftwarePackage {
    param([int]$Choice)
    $packages = switch ($Choice) {
        1 { @("Mozilla.Firefox", "Brave.Brave") }
        2 { @("VideoLAN.VLC", "OBSProject.OBSStudio") }
        3 { @("7zip.7zip", "Microsoft.PowerToys", "Microsoft.WindowsTerminal") }
        4 { @("Git.Git", "Microsoft.VisualStudioCode", "Python.Python.3.12") }
        5 { @("Discord.Discord", "OpenWhisperSystems.Signal") }
        default { @() }
    }
    if ($packages.Count -eq 0) { return }

    # Check if winget is available
    $winget = Get-Command winget -ErrorAction SilentlyContinue
    if (-not $winget) {
        Write-BLLog "winget not found. Installing App Installer from MS Store..." "WARN"
        # Fallback: direct MSIX bundle link (simplified)
        Write-BLLog "Please install App Installer from Microsoft Store manually." "ERROR"
        return
    }

    foreach ($pkg in $packages) {
        Write-BLLog "Installing $pkg via winget..." "INFO"
        try {
            winget install --id $pkg --accept-source-agreements --accept-package-agreements -e --silent
            Write-BLLog "$pkg installed successfully." "SUCCESS"
        }
        catch {
            Write-BLLog "Failed to install $pkg : $_" "ERROR"
        }
    }
    Write-Host ""
    Write-Host "    Press any key to continue..." -ForegroundColor DarkGray
    $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
}

# ─── Diagnostics ────────────────────────────────────────────────────────────
function Show-Diagnostics {
    Clear-Host
    Show-AsciiArt
    Write-Host "    THE DIAGNOSTIC — System inventory:" -ForegroundColor Cyan
    Write-Host ""

    $os = Get-CimInstance Win32_OperatingSystem
    $cpu = Get-CimInstance Win32_Processor | Select-Object -First 1
    $ram = [math]::Round($os.TotalVisibleMemorySize / 1MB, 2)
    $disk = Get-CimInstance Win32_LogicalDisk -Filter "DeviceID='C:'" | Select-Object @{N="FreeGB";E={[math]::Round($_.FreeSpace/1GB,2)}}, @{N="TotalGB";E={[math]::Round($_.Size/1GB,2)}}
    $uptime = (Get-Date) - $os.LastBootUpTime

    Write-Host "    OS:        $($os.Caption) $($os.Version)" -ForegroundColor White
    Write-Host "    CPU:       $($cpu.Name)" -ForegroundColor White
    Write-Host "    RAM:       $ram GB" -ForegroundColor White
    Write-Host "    Disk C:    $($disk.FreeGB) GB free / $($disk.TotalGB) GB total" -ForegroundColor White
    Write-Host "    Uptime:    $($uptime.Days)d $($uptime.Hours)h $($uptime.Minutes)m" -ForegroundColor White
    Write-Host "    PowerShell: $($PSVersionTable.PSVersion)" -ForegroundColor White
    Write-Host ""

    # Check for common bloatware
    Write-Host "    Detected Preinstalled Apps (sample):" -ForegroundColor Yellow
    $bloat = @("Microsoft.BingNews","Microsoft.BingWeather","Microsoft.GetHelp","Microsoft.Getstarted","Microsoft.Messaging","Microsoft.Microsoft3DViewer","Microsoft.MicrosoftSolitaireCollection","Microsoft.NetworkSpeedTest","Microsoft.News","Microsoft.Office.Lens","Microsoft.Office.Sway","Microsoft.OneConnect","Microsoft.People","Microsoft.Print3D","Microsoft.SkypeApp","Microsoft.WindowsAlarms","Microsoft.WindowsCamera","Microsoft.windowscommunicationsapps","Microsoft.WindowsFeedbackHub","Microsoft.WindowsMaps","Microsoft.WindowsSoundRecorder","Microsoft.Xbox.TCUI","Microsoft.XboxApp","Microsoft.XboxGameOverlay","Microsoft.XboxGamingOverlay","Microsoft.XboxIdentityProvider","Microsoft.XboxSpeechToTextOverlay","Microsoft.ZuneMusic","Microsoft.ZuneVideo")
    $installed = Get-AppxPackage | Where-Object { $bloat -contains $_.Name }
    if ($installed) {
        $installed | ForEach-Object { Write-Host "      - $($_.Name)" -ForegroundColor DarkGray }
    } else {
        Write-Host "      None detected (or already removed)" -ForegroundColor Green
    }

    Write-Host ""
    Write-Host "    Press any key to continue..." -ForegroundColor DarkGray
    $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
}

# ─── The Ledger (Logs) ──────────────────────────────────────────────────────
function Show-Ledger {
    Clear-Host
    Show-AsciiArt
    Write-Host "    THE LEDGER — All changes are recorded:" -ForegroundColor Cyan
    Write-Host ""
    if (Test-Path $LogFile) {
        Get-Content $LogFile | ForEach-Object { Write-Host "    $_" -ForegroundColor DarkGray }
    } else {
        Write-Host "    No entries yet. The fire has not touched this shelf." -ForegroundColor DarkGray
    }
    Write-Host ""
    Write-Host "    Log file: $LogFile" -ForegroundColor DarkGray
    Write-Host ""
    Write-Host "    Press any key to continue..." -ForegroundColor DarkGray
    $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
}

# ─── About ──────────────────────────────────────────────────────────────────
function Show-About {
    Clear-Host
    Show-AsciiArt
    Write-Host @"

    The Burning Library WinUtility is not a debloater.
    It is a question engine.

    Every tweak you apply is a vote for what kind of system you want
    to live inside. Every piece of software you install is a voice
    in the symposium.

    This tool asks: Who built your machine? Who profits from its
    defaults? What would it look like if it were yours?

    Philosophy:
    - Every change is logged. Accountability is not optional.
    - Every tweak is reversible. The only sin is to stop asking.
    - No silent destruction. You see what burns.

    Credits:
    - Architecture inspired by Chris Titus Tech's WinUtil
    - Philosophy inspired by The Symposium of Olympus
    - Built for those who question their tools.

    Repository: $BL_Repo
"@ -ForegroundColor DarkGray
    Write-Host ""
    Write-Host "    Press any key to continue..." -ForegroundColor DarkGray
    $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
}

# ─── Main Loop ──────────────────────────────────────────────────────────────
function Start-BurningLibrary {
    Request-Elevation
    Write-BLLog "Burning Library WinUtility v$BL_Version started."

    do {
        Show-MainMenu
        $choice = Read-Host "    Enter your selection"
        switch ($choice.Trim().ToUpper()) {
            "1" {
                do {
                    Show-TweaksMenu
                    $tweakChoice = Read-Host "    Select a tweak"
                    if ($tweakChoice -match '^\d+$') {
                        Invoke-Tweak -Choice ([int]$tweakChoice)
                    }
                } while ($tweakChoice.Trim().ToUpper() -ne "B")
            }
            "2" {
                do {
                    Show-SoftwareMenu
                    $swChoice = Read-Host "    Select a package"
                    if ($swChoice -match '^\d+$') {
                        Install-SoftwarePackage -Choice ([int]$swChoice)
                    }
                } while ($swChoice.Trim().ToUpper() -ne "B")
            }
            "3" { Show-Diagnostics }
            "4" { Show-Ledger }
            "5" { Show-About }
            "Q" { 
                Write-BLLog "User exited. The library remains." "INFO"
                Write-Host "`n    The fire continues. The books remain. Goodbye.`n" -ForegroundColor DarkYellow
                exit 
            }
            default {
                Write-BLLog "Invalid menu selection: $choice" "WARN"
            }
        }
    } while ($true)
}

# ─── Entry Point ────────────────────────────────────────────────────────────
if ($Silent -and $ConfigPath) {
    # Future: JSON config-driven silent mode
    Write-BLLog "Silent mode with config not yet implemented." "WARN"
} else {
    Start-BurningLibrary
}
