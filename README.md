# Rush — update site (GitHub)

This folder is a ready-to-push GitHub repository that hosts the Rush download page and the
auto-update manifest (`latest.json`).

`Rush.exe` is 120 MB, so it is **not committed to git** — it's published as a **GitHub Release
asset** instead (GitHub blocks files over 100 MB in the repo tree).

## One-time setup

1. Create a public repo on GitHub called `rush` (no README/template).
2. Push this folder:

   ```powershell
   cd C:\Users\Franc\Desktop\rush\site
   git add .
   git commit -m "Rush update site v1.1.0"
   git remote add origin https://github.com/YOUR-USERNAME/rush.git
   git push -u origin main
   ```

3. Enable Pages: repo **Settings → Pages → Source: GitHub Actions**.
   The included workflow deploys on every push to `main`.
   Site: `https://YOUR-USERNAME.github.io/rush/`
   Manifest: `https://YOUR-USERNAME.github.io/rush/latest.json`

4. Create the release with the exe:
   - repo **Releases → Draft a new release**
   - tag: `v1.1.0`, title `Rush v1.1.0`
   - attach `Rush.exe` (from this folder) as the release asset
   - publish the release
   - its download URL is:
     `https://github.com/YOUR-USERNAME/rush/releases/download/v1.1.0/Rush.exe`

5. Point the site + app at your real URLs (replaces `YOUR-USERNAME` in `latest.json` and in the
   app's default manifest URL), then commit + push:

   ```powershell
   .\publish.ps1 -Version 1.1.0 -SiteUrl "https://YOUR-USERNAME.github.io/rush" -ExeUrl "https://github.com/YOUR-USERNAME/rush/releases/download/v1.1.0/Rush.exe" -Notes "Spotify window in the mac render","Status bar shows song + artist + time (Spicetify compatible)","Minimized Rush restores from dock/taskbar"
   git add . && git commit -m "Point update URLs at GitHub" && git push
   ```

## Releasing a new version

```powershell
.\publish.ps1 -Version 1.2.0 -SiteUrl "https://YOUR-USERNAME.github.io/rush" -ExeUrl "https://github.com/YOUR-USERNAME/rush/releases/download/v1.2.0/Rush.exe" -Notes "Change one","Change two"
# then: create GitHub release v1.2.0 and attach Rush.exe, commit + push the site
git add . && git commit -m "Rush v1.2.0" && git push
```

Apps on older versions show the patch-notes window on next launch and can **Restart to update**.
