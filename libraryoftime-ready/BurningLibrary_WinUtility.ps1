# Burning Library WinUtility v1.0.0
# Your repo: https://github.com/takeanickortwo-dot/libraryoftime
# Run via: irm https://takeanickortwo-dot.github.io/libraryoftime/BurningLibrary_WinUtility.ps1 | iex

[CmdletBinding()]
param([switch]$Silent)

$ErrorActionPreference = "Stop"

# ─── Branding ───────────────────────────────────────────────────────────────
$BL_Version = "1.0.0"
$BL_Repo = "https://github.com/takeanickortwo-dot/libraryoftime"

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

function Test-Admin {
    $p = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
    return $p.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Request-Elevation {
    if (-not (Test-Admin)) {
        Write-Host "[!] Need Admin rights. Relaunching..." -ForegroundColor Red
        Start-Process powershell.exe -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`"" -Verb RunAs
        exit
    }
}

$LogDir = "$env:TEMP\BurningLibrary"
if (-not (Test-Path $LogDir)) { New-Item -ItemType Directory -Path $LogDir -Force | Out-Null }
$LogFile = "$LogDir\burninglibrary_$(Get-Date -Format 'yyyyMMdd_HHmmss').log"

function Write-BLLog($Message, $Level="INFO") {
    $ts = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $entry = "[$ts] [$Level] $Message"
    Add-Content -Path $LogFile -Value $entry
    switch ($Level) {
        "ERROR" { Write-Host $entry -ForegroundColor Red }
        "WARN"  { Write-Host $entry -ForegroundColor Yellow }
        "SUCCESS" { Write-Host $entry -ForegroundColor Green }
        default { Write-Host $entry -ForegroundColor Gray }
    }
}

function Set-BLReg($Path,$Name,$Value,$Type="DWord") {
    try {
        if (-not (Test-Path $Path)) { New-Item -Path $Path -Force | Out-Null }
        Set-ItemProperty -Path $Path -Name $Name -Value $Value -Type $Type -Force
        Write-BLLog "Set $Path\$Name = $Value" "SUCCESS"
    } catch { Write-BLLog "Failed $Path\$Name : $_" "ERROR" }
}

function Remove-BLReg($Path,$Name) {
    try {
        if (Test-Path "$Path\$Name") { Remove-ItemProperty -Path $Path -Name $Name -Force; Write-BLLog "Removed $Path\$Name" "SUCCESS" }
    } catch { Write-BLLog "Failed removing $Path\$Name : $_" "ERROR" }
}

function Show-MainMenu {
    Clear-Host; Show-AsciiArt
    Write-Host "    MAIN HALL — Pick a number:" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "    [1]  System Tweaks        — Privacy, telemetry, performance" -ForegroundColor White
    Write-Host "    [2]  Software Curator     — Install apps via winget" -ForegroundColor White
    Write-Host "    [3]  Diagnostics          — System health check" -ForegroundColor White
    Write-Host "    [4]  The Ledger           — View change log" -ForegroundColor White
    Write-Host "    [5]  About                — What this is" -ForegroundColor White
    Write-Host "    [Q]  Exit                 — Close the Library" -ForegroundColor DarkGray
    Write-Host ""
}

function Show-TweaksMenu {
    Clear-Host; Show-AsciiArt
    Write-Host "    CHAMBER OF TWEAKS — Pick a number:" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "    [1]  Disable Telemetry & Data Collection" -ForegroundColor White
    Write-Host "    [2]  Disable Cortana & Web Search in Start" -ForegroundColor White
    Write-Host "    [3]  Enable Dark Mode System-Wide" -ForegroundColor White
    Write-Host "    [4]  Disable Startup Delay for Apps" -ForegroundColor White
    Write-Host "    [5]  Show File Extensions & Hidden Files" -ForegroundColor White
    Write-Host "    [6]  Disable Sticky Keys Prompt" -ForegroundColor White
    Write-Host "    [7]  RESTORE ALL DEFAULTS (Undo everything)" -ForegroundColor Yellow
    Write-Host "    [B]  Back to Main Hall" -ForegroundColor DarkGray
    Write-Host ""
}

function Invoke-Tweak($Choice) {
    switch ($Choice) {
        1 {
            Write-BLLog "Disabling Telemetry..." "WARN"
            Set-BLReg "HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection" "AllowTelemetry" 0
            Set-BLReg "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\DataCollection" "AllowTelemetry" 0
            Stop-Service DiagTrack -Force -ErrorAction SilentlyContinue
            Set-Service DiagTrack -StartupType Disabled -ErrorAction SilentlyContinue
            Write-BLLog "Telemetry disabled." "SUCCESS"
        }
        2 {
            Write-BLLog "Disabling Cortana..." "WARN"
            Set-BLReg "HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search" "AllowCortana" 0
            Set-BLReg "HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search" "DisableWebSearch" 1
            Set-BLReg "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Search" "BingSearchEnabled" 0
            Write-BLLog "Cortana disabled." "SUCCESS"
        }
        3 {
            Write-BLLog "Enabling Dark Mode..." "INFO"
            Set-BLReg "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Themes\Personalize" "AppsUseLightTheme" 0
            Set-BLReg "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Themes\Personalize" "SystemUsesLightTheme" 0
            Write-BLLog "Dark mode on. Logoff/logon to see full effect." "SUCCESS"
        }
        4 {
            Write-BLLog "Disabling startup delay..." "INFO"
            Set-BLReg "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Serialize" "StartupDelayInMSec" 0
            Write-BLLog "Startup delay removed." "SUCCESS"
        }
        5 {
            Write-BLLog "Showing hidden files..." "INFO"
            Set-BLReg "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced" "HideFileExt" 0
            Set-BLReg "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced" "Hidden" 1
            Stop-Process -Name explorer -Force -ErrorAction SilentlyContinue; Start-Process explorer
            Write-BLLog "Hidden files visible." "SUCCESS"
        }
        6 {
            Set-BLReg "HKCU:\Control Panel\Accessibility\StickyKeys" "Flags" "506"
            Write-BLLog "Sticky keys prompt disabled." "SUCCESS"
        }
        7 {
            Write-BLLog "Restoring defaults..." "WARN"
            Remove-BLReg "HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection" "AllowTelemetry"
            Remove-BLReg "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\DataCollection" "AllowTelemetry"
            Set-Service DiagTrack -StartupType Automatic -ErrorAction SilentlyContinue
            Remove-BLReg "HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search" "AllowCortana"
            Remove-BLReg "HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search" "DisableWebSearch"
            Remove-BLReg "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Search" "BingSearchEnabled"
            Set-BLReg "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Themes\Personalize" "AppsUseLightTheme" 1
            Set-BLReg "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Themes\Personalize" "SystemUsesLightTheme" 1
            Remove-BLReg "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Serialize" "StartupDelayInMSec"
            Set-BLReg "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced" "HideFileExt" 1
            Set-BLReg "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced" "Hidden" 2
            Set-BLReg "HKCU:\Control Panel\Accessibility\StickyKeys" "Flags" "510"
            Stop-Process -Name explorer -Force -ErrorAction SilentlyContinue; Start-Process explorer
            Write-BLLog "All defaults restored." "SUCCESS"
        }
        default { Write-BLLog "Unknown choice: $Choice" "ERROR" }
    }
    Write-Host ""; Write-Host "    Press any key..." -ForegroundColor DarkGray
    $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
}

function Show-SoftwareMenu {
    Clear-Host; Show-AsciiArt
    Write-Host "    THE CURATOR — Pick a package:" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "    [1]  Browsers        — Firefox, Brave" -ForegroundColor White
    Write-Host "    [2]  Media           — VLC, OBS Studio" -ForegroundColor White
    Write-Host "    [3]  Utilities       — 7-Zip, PowerToys, Terminal" -ForegroundColor White
    Write-Host "    [4]  Dev Tools       — Git, VS Code, Python" -ForegroundColor White
    Write-Host "    [5]  Communication   — Discord, Signal" -ForegroundColor White
    Write-Host "    [B]  Back" -ForegroundColor DarkGray
    Write-Host ""
}

function Install-SW($Choice) {
    $pkgs = switch ($Choice) {
        1 { @("Mozilla.Firefox", "Brave.Brave") }
        2 { @("VideoLAN.VLC", "OBSProject.OBSStudio") }
        3 { @("7zip.7zip", "Microsoft.PowerToys", "Microsoft.WindowsTerminal") }
        4 { @("Git.Git", "Microsoft.VisualStudioCode", "Python.Python.3.12") }
        5 { @("Discord.Discord", "OpenWhisperSystems.Signal") }
        default { @() }
    }
    if ($pkgs.Count -eq 0) { return }
    $winget = Get-Command winget -ErrorAction SilentlyContinue
    if (-not $winget) {
        Write-BLLog "winget not found. Install 'App Installer' from Microsoft Store." "ERROR"
        return
    }
    foreach ($pkg in $pkgs) {
        Write-BLLog "Installing $pkg..." "INFO"
        try {
            winget install --id $pkg --accept-source-agreements --accept-package-agreements -e --silent
            Write-BLLog "$pkg installed." "SUCCESS"
        } catch { Write-BLLog "Failed $pkg : $_" "ERROR" }
    }
    Write-Host ""; Write-Host "    Press any key..." -ForegroundColor DarkGray
    $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
}

function Show-Diagnostics {
    Clear-Host; Show-AsciiArt
    Write-Host "    DIAGNOSTICS:" -ForegroundColor Cyan; Write-Host ""
    $os = Get-CimInstance Win32_OperatingSystem
    $cpu = Get-CimInstance Win32_Processor | Select -First 1
    $ram = [math]::Round($os.TotalVisibleMemorySize / 1MB, 2)
    $disk = Get-CimInstance Win32_LogicalDisk -Filter "DeviceID='C:'" | Select @{N="FreeGB";E={[math]::Round($_.FreeSpace/1GB,2)}}, @{N="TotalGB";E={[math]::Round($_.Size/1GB,2)}}
    $up = (Get-Date) - $os.LastBootUpTime
    Write-Host "    OS:        $($os.Caption) $($os.Version)" -ForegroundColor White
    Write-Host "    CPU:       $($cpu.Name)" -ForegroundColor White
    Write-Host "    RAM:       $ram GB" -ForegroundColor White
    Write-Host "    Disk C:    $($disk.FreeGB) GB free / $($disk.TotalGB) GB total" -ForegroundColor White
    Write-Host "    Uptime:    $($up.Days)d $($up.Hours)h $($up.Minutes)m" -ForegroundColor White
    Write-Host "    PS Ver:    $($PSVersionTable.PSVersion)" -ForegroundColor White
    Write-Host ""
    Write-Host "    Press any key..." -ForegroundColor DarkGray
    $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
}

function Show-Ledger {
    Clear-Host; Show-AsciiArt
    Write-Host "    THE LEDGER:" -ForegroundColor Cyan; Write-Host ""
    if (Test-Path $LogFile) { Get-Content $LogFile | ForEach { Write-Host "    $_" -ForegroundColor DarkGray } }
    else { Write-Host "    No entries yet." -ForegroundColor DarkGray }
    Write-Host ""; Write-Host "    Log: $LogFile" -ForegroundColor DarkGray
    Write-Host ""; Write-Host "    Press any key..." -ForegroundColor DarkGray
    $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
}

function Show-About {
    Clear-Host; Show-AsciiArt
    Write-Host @"

    This tool asks: Who built your machine? Who profits from its defaults?
    Every change is logged. Every tweak is reversible.

    Inspired by Chris Titus Tech WinUtil & The Symposium of Olympus.
    Repo: $BL_Repo
"@ -ForegroundColor DarkGray
    Write-Host ""; Write-Host "    Press any key..." -ForegroundColor DarkGray
    $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
}

function Start-BurningLibrary {
    Request-Elevation
    Write-BLLog "Burning Library started."
    do {
        Show-MainMenu
        $c = Read-Host "    Enter number"
        switch ($c.Trim().ToUpper()) {
            "1" { do { Show-TweaksMenu; $t = Read-Host "    Pick tweak"; if ($t -match '^\d+$') { Invoke-Tweak ([int]$t) } } while ($t.Trim().ToUpper() -ne "B") }
            "2" { do { Show-SoftwareMenu; $s = Read-Host "    Pick package"; if ($s -match '^\d+$') { Install-SW ([int]$s) } } while ($s.Trim().ToUpper() -ne "B") }
            "3" { Show-Diagnostics }
            "4" { Show-Ledger }
            "5" { Show-About }
            "Q" { Write-BLLog "Exiting." "INFO"; Write-Host "`n    Goodbye.`n" -ForegroundColor DarkYellow; exit }
            default { Write-BLLog "Invalid: $c" "WARN" }
        }
    } while ($true)
}

Start-BurningLibrary
