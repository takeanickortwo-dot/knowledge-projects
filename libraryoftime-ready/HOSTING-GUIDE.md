# DUMBED-DOWN HOSTING GUIDE

Your repo: **https://github.com/takeanickortwo-dot/libraryoftime**

Your goal: Let people run this command in PowerShell:

```powershell
irm https://takeanickortwo-dot.github.io/libraryoftime/BurningLibrary_WinUtility.ps1 | iex
```

---

## STEP 1: Upload the files (2 minutes)

1. Go to **https://github.com/takeanickortwo-dot/libraryoftime**
2. Click the button that says **"Add file"** (near the top right)
3. Click **"Upload files"**
4. Drag these 3 files from your computer into the box:
   - `BurningLibrary_WinUtility.ps1`
   - `index.html`
   - `README.md`
5. Scroll down. Type `initial upload` in the box that says "Commit changes..."
6. Click the green **"Commit changes"** button

Done. Your files are now on GitHub.

---

## STEP 2: Turn on GitHub Pages (1 minute)

1. Still on your repo page, look at the top menu. Click **"Settings"**
2. In the left sidebar, scroll down and click **"Pages"**
3. Under "Source", you will see a dropdown that says **"Deploy from a branch"**
4. Click the dropdown under "Branch" and pick **"main"**
5. Click **"Save"**
6. Wait 30 seconds. You'll see a green box at the top that says:
   > "Your site is ready to be published at **https://takeanickortwo-dot.github.io/libraryoftime/**"

Done. Your site is live.

---

## STEP 3: Wait (2 to 5 minutes)

GitHub Pages is slow the first time. Go make coffee.

Then open this in your browser to test:

```
https://takeanickortwo-dot.github.io/libraryoftime/
```

You should see a black page with a flame emoji and your one-liner.

---

## STEP 4: Test the PowerShell command (1 minute)

1. Press **Windows key**, type `powershell`, right-click **"Windows PowerShell"**, click **"Run as administrator"**
2. Copy and paste this exact command:

```powershell
irm https://takeanickortwo-dot.github.io/libraryoftime/BurningLibrary_WinUtility.ps1 | iex
```

3. Press Enter

You should see the Burning Library ASCII art and a menu.

---

## If something breaks

| Problem | Fix |
|---------|-----|
| "Execution of scripts is disabled" | Run: `Set-ExecutionPolicy RemoteSigned -Scope CurrentUser` |
| "The request was aborted" | Wait 5 more minutes. GitHub Pages is still warming up. |
| Page shows 404 | Go back to Settings > Pages and make sure "main" is selected |
| Nothing happens in PowerShell | Make sure you ran PowerShell **as Administrator** |

---

## Your URLs (bookmark these)

| What | URL |
|------|-----|
| Landing page | https://takeanickortwo-dot.github.io/libraryoftime/ |
| Raw script (for irm pipe iex) | https://takeanickortwo-dot.github.io/libraryoftime/BurningLibrary_WinUtility.ps1 |
| GitHub repo | https://github.com/takeanickortwo-dot/libraryoftime |

---

That is it. 4 steps. No coding required.
