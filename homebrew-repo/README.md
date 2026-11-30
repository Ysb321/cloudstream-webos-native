# Your Own Homebrew Channel Repository

Host these files anywhere over HTTPS (GitHub Pages, your own server, Cloudflare Pages, etc.)
to install CSWeb TV directly from your repo on any LG webOS TV.

## Files

| File | What it does |
|---|---|
| `repo.json` | **Repo index** — the Homebrew Channel reads this first. It lists every app in your repo. |
| `org.csweb.tv.json` | Manifest for the **main** package (64-bit, webOS ≥6.0) |
| `org.csweb.tv.legacy.json` | Manifest for the **legacy** package (32-bit, webOS ≥3.0) |

## How to use

1. **Copy** this entire `homebrew-repo/` folder to your hosting (see below for options)
2. **Download** the real `.ipk` files from [CSWeb TV releases](https://github.com/sostk/cloudstream-webos-native/releases) and place them next to the JSON files (or update `ipkUrl` to point anywhere)
3. **Compute SHA-256** of each `.ipk`: `sha256sum org.csweb.tv_*.ipk` and paste it into the manifest JSON
4. **On your TV:** open the Homebrew Channel → Settings → Add Repository → enter your repo URL:
   ```
   https://your-domain.com/homebrew-repo/repo.json
   ```
5. CSWeb TV will appear in the channel's app list. Press Install.

## Hosting options (any HTTPS works)

### Option A: GitHub Pages (free, easiest)
1. Create a new GitHub repo (e.g. `your-username/csweb-tv-repo`)
2. Push these files to the `main` branch
3. Go to Settings → Pages → enable GitHub Pages from `main` branch
4. Your repo URL is: `https://your-username.github.io/csweb-tv-repo/repo.json`

### Option B: Your own web server
Just put the files in any web-accessible directory with HTTPS. Done.

### Option C: Cloudflare Pages / Netlify / Vercel
Connect a repo, push the files, get an HTTPS URL. Same process.

## Updating apps

When you want to push a new version:
1. Update the `version` field in the manifest JSON
2. Update `ipkUrl` to the new `.ipk` filename
3. Update `ipkHash.sha256` with the new file's hash
4. The Homebrew Channel will show an "Update" button automatically
