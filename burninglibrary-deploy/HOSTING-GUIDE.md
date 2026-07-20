# 🚀 Burning Library — Hosting Guide

You have **three options** to go live. Each takes under 5 minutes.

---

## Option A: GitHub Pages (Free, Instant, No Domain Needed)

**Best if:** You already have a GitHub account.

### Step 1: Create the repo
```bash
# In your terminal (or use GitHub web UI)
gh repo create burninglibrary-winutil --public --clone
cd burninglibrary-winutil
# Copy all files from this package into the folder
git add .
git commit -m "Initial deploy"
git push origin main
```

### Step 2: Enable GitHub Pages
1. Go to `https://github.com/YOURNAME/burninglibrary-winutil/settings/pages`
2. Under "Source", select **GitHub Actions**
3. The workflow in `.github/workflows/deploy.yml` will run automatically

### Step 3: Your URL
```
https://YOURNAME.github.io/burninglibrary-winutil/BurningLibrary_WinUtility.ps1
```

### One-liner for users:
```powershell
irm https://YOURNAME.github.io/burninglibrary-winutil/BurningLibrary_WinUtility.ps1 | iex
```

---

## Option B: Netlify (Free, Custom Domain, 2-Click Deploy)

**Best if:** You want a custom domain later.

### Step 1: Deploy
[![Deploy to Netlify](https://www.netlify.com/img/deploy/button.svg)](https://app.netlify.com/start/deploy?repository=https://github.com/YOURNAME/burninglibrary-winutil)

*(Replace YOURNAME with your GitHub username after pushing to GitHub)*

Or manually:
1. Go to [netlify.com](https://netlify.com) → "Add new site" → "Deploy manually"
2. Drag and drop this entire folder

### Step 2: Your URL
Netlify gives you a random subdomain like `burninglibrary-abc123.netlify.app`

### One-liner for users:
```powershell
irm https://burninglibrary-abc123.netlify.app/bl | iex
```

### Optional: Custom domain
In Netlify dashboard → Domain settings → Add custom domain → `burninglibrary.dev` (or whatever you buy on Namecheap/Cloudflare)

---

## Option C: Vercel (Free, Fastest CDN, Edge Network)

**Best if:** You want global edge caching.

### Step 1: Install Vercel CLI
```bash
npm i -g vercel
```

### Step 2: Deploy
```bash
cd burninglibrary-deploy
vercel --prod
```

### Step 3: Your URL
Vercel gives you `burninglibrary-winutil.vercel.app`

### One-liner for users:
```powershell
irm https://burninglibrary-winutil.vercel.app/bl | iex
```

---

## 🔒 Security Checklist

Before sharing your URL:

- [ ] Review `BurningLibrary_WinUtility.ps1` — make sure you agree with every tweak
- [ ] Test on a VM or spare machine first
- [ ] The script auto-elevates — warn users they will get a UAC prompt
- [ ] Consider pinning to a specific commit hash for stability:
  ```powershell
  irm https://YOURNAME.github.io/burninglibrary-winutil/BurningLibrary_WinUtility.ps1?ref=v1.0.0 | iex
  ```

---

## 🎨 Branding Quick-Reference

| Element | Current Value | Where to Change |
|---------|---------------|-----------------|
| ASCII art title | "Burning Library" | Line 25 of `.ps1` |
| Repo URL | `https://github.com/yourname/...` | Line 18 of `.ps1` |
| Version | `1.0.0` | Line 17 of `.ps1` |
| Landing page title | "Burning Library WinUtility" | `index.html` |
| Command text | `irm ... \| iex` | `index.html` line 67 |

---

## 📋 File Manifest

```
burninglibrary-deploy/
├── BurningLibrary_WinUtility.ps1   ← The engine
├── index.html                       ← Landing page
├── README.md                        ← Documentation
├── netlify.toml                     ← Netlify config
├── vercel.json                      ← Vercel config
├── _redirects                       ← Netlify short URLs
├── .github/
│   └── workflows/
│       └── deploy.yml               ← GitHub Pages auto-deploy
└── HOSTING-GUIDE.md                 ← This file
```

---

## 🆘 Troubleshooting

**"Execution of scripts is disabled on this system"**
→ Run PowerShell as Admin, then:
```powershell
Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser
```

**"irm : The request was aborted"**
→ GitHub Pages may rate-limit. Use Netlify or Vercel instead.

**"winget not found"**
→ Windows 10 users need App Installer from MS Store. The script will warn them.

---

*The fire is lit. The shelf is yours.*
