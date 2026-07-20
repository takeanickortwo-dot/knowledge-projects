# 🔥 Burning Library WinUtility

> *"The only sin is to stop asking. The only death is certainty."*

A Windows system tuning and software curation framework, inspired by the architecture of [Chris Titus Tech's WinUtil](https://github.com/ChrisTitusTech/winutil) but built on a different philosophy: **every change is logged, every tweak is reversible, and no silent destruction is permitted.**

---

## Quick Start (One-Liner Install)

Once hosted, invoke the utility from any PowerShell terminal:

```powershell
irm https://yourdomain.com/burninglibrary | iex
```

Or download and run locally:

```powershell
# Download
Invoke-WebRequest -Uri "https://raw.githubusercontent.com/YOURNAME/burninglibrary-winutil/main/BurningLibrary_WinUtility.ps1" -OutFile "$env:TEMP\BL_WinUtil.ps1"

# Execute
& "$env:TEMP\BL_WinUtil.ps1"
```

---

## What It Does

| Chamber | Function |
|---------|----------|
| **System Tweaks** | Privacy hardening, telemetry disable, dark mode, file visibility, startup optimization |
| **Software Curator** | One-click install of essential apps via `winget` (browsers, media, dev tools, utilities) |
| **Diagnostics** | System inventory, bloatware detection, uptime and resource reporting |
| **The Ledger** | Complete audit trail of every registry change and service modification |
| **Undo** | Built-in "Restore All Defaults" — every tweak can be rolled back |

---

## Architecture

### The `irm | iex` Pattern

Like WinUtil, Burning Library uses the **Invoke-RestMethod → Invoke-Expression** pipeline:

```
irm (Invoke-RestMethod)  →  Downloads the script from a raw URL
iex (Invoke-Expression)  →  Executes it in the current session
```

**Security note:** This pattern requires trust. Always host the script yourself or verify the source. The Burning Library script is fully open-source and readable — no obfuscation, no remote payloads.

### Registry Safety

Every registry modification uses helper functions that:
- Create missing paths automatically
- Log every change with timestamp
- Support one-click reversal via the "Restore All Defaults" option

### Elevation Handling

The script detects if it's running as Administrator and auto-elevates via UAC prompt if system tweaks are requested. Software installs via `winget` can run in user context.

---

## Hosting Your Own

### Option 1: GitHub Raw (Free)

1. Fork this repository
2. Push `BurningLibrary_WinUtility.ps1` to your `main` branch
3. Your raw URL will be:
   ```
   https://raw.githubusercontent.com/YOURNAME/burninglibrary-winutil/main/BurningLibrary_WinUtility.ps1
   ```
4. Create a simple launcher script:
   ```powershell
   irm https://raw.githubusercontent.com/YOURNAME/burninglibrary-winutil/main/BurningLibrary_WinUtility.ps1 | iex
   ```

### Option 2: Netlify / Vercel (Custom Domain)

1. Deploy this repo to Netlify or Vercel
2. Point your domain (e.g., `burninglibrary.dev`) to it
3. Serve the `.ps1` file with proper MIME type (`text/plain` or `application/x-powershell`)
4. Users run:
   ```powershell
   irm https://burninglibrary.dev/BurningLibrary_WinUtility.ps1 | iex
   ```

### Option 3: Shortened Command (Like `christitus.com/win`)

Create a URL shortener or redirect:
- `yourdomain.com/bl` → redirects to raw GitHub script
- Users type: `irm yourdomain.com/bl | iex`

Example using a simple HTML redirect page:
```html
<!-- index.html at yourdomain.com/bl -->
<meta http-equiv="refresh" content="0; url=https://raw.githubusercontent.com/.../BurningLibrary_WinUtility.ps1">
```

---

## Philosophy vs. WinUtil

| | Chris Titus WinUtil | Burning Library WinUtility |
|---|---|---|
| **Goal** | Debloat and optimize Windows | Question the defaults and own your system |
| **Logging** | Minimal | Complete ledger of every change |
| **Undo** | Partial | One-click full restore |
| **Branding** | Tech/utilitarian | Literary/philosophical |
| **Scope** | Comprehensive (100+ tweaks) | Curated (essential tweaks only) |
| **Tone** | Direct, efficient | Reflective, documented |

**They are complementary.** Use WinUtil for heavy lifting. Use Burning Library when you want to understand *why* you're changing something.

---

## Extending the Utility

### Adding New Tweaks

Edit the `Invoke-Tweak` function in the `.ps1` file:

```powershell
8 {
    Write-BLLog "Applying: Your Custom Tweak" "INFO"
    Set-BLRegistryValue "HKCU:\..." "YourValue" 1
    Write-BLLog "Custom tweak applied." "SUCCESS"
}
```

### Adding Software Packages

Edit the `Install-SoftwarePackage` function. Find winget package IDs via:

```powershell
winget search "Application Name"
```

### Silent/Config Mode (Planned)

Future versions will support JSON-driven silent deployment:

```powershell
irm https://yourdomain.com/bl | iex -ConfigPath "C:\config.json"
```

---

## Safety & Ethics

1. **Read before you run.** The entire script is visible source. No compiled binaries. No remote downloads.
2. **Log everything.** Every change is written to `%TEMP%\BurningLibrary\*.log`.
3. **Reversible.** The "Restore All Defaults" option undoes all registry tweaks.
4. **Non-destructive.** The script does not delete files, remove system components, or modify protected system areas.

---

## License

MIT — but the ideas are public domain. The fire belongs to everyone.

---

## Credits

- **Architecture inspiration:** [Chris Titus Tech](https://www.youtube.com/@ChrisTitusTech) and [WinUtil](https://github.com/ChrisTitusTech/winutil)
- **Philosophical framework:** *The Symposium of Olympus* / *The Burning Library*
- **Built for:** Those who ask what their tools cost.
