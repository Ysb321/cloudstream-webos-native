# Homebrew Channel Repository — raw.githubusercontent.com

Install CSWeb TV directly from this repo on your LG webOS TV. **No separate hosting needed.**

## Install on your TV (2 steps)

### 1. On your TV: open Homebrew Channel → Settings → Add Repository

Paste this URL:

```
https://raw.githubusercontent.com/Ysb321/cloudstream-webos-native/main/homebrew-repo/repo.json
```

### 2. CSWeb TV appears in the app list → press Install

| Package | For TVs |
|---|---|
| **CSWeb TV** | 64-bit kernel, webOS ≥6.0 (2021+ models) |
| **CSWeb TV Legacy** | 32-bit kernel, webOS 3.x–4.x (older models) |

Don't know which? Install **Legacy** — it works on both.

---

## Files

| File | Purpose |
|---|---|
| `repo.json` | Repo index — **paste this URL into the Homebrew Channel** |
| `org.csweb.tv.json` | Main package manifest (64-bit) |
| `org.csweb.tv.legacy.json` | Legacy package manifest (32-bit) |

The JSON files are served by `raw.githubusercontent.com` straight from this repo.
The IPK files are downloaded from GitHub Releases (fast CDN, proper binary serving).

---

## Build your own IPK

```bash
# Legacy (old TVs, 32-bit ARM):
tools/build-ipk.sh --legacy

# Main (new TVs, 64-bit ARM):
tools/build-ipk.sh
```

Then update the SHA-256 in the manifest:
```bash
homebrew-repo/update-manifest.sh homebrew-repo/org.csweb.tv.legacy.json dist/org.csweb.tv.legacy_0.9.2_arm.ipk
```

---

## Update to a new version

1. Build the new IPK: `tools/build-ipk.sh --legacy --version 0.9.3`
2. Create a GitHub release with the IPK as an asset
3. Update `version` and `ipkUrl` in the manifest JSON
4. Update `ipkHash.sha256`
5. Push to `main` — the Homebrew Channel picks it up automatically
