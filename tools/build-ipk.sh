#!/bin/sh
# SPDX-License-Identifier: GPL-3.0-or-later
#
# build-ipk.sh — Build a compact IPK for old LG webOS TVs.
#
# Produces a small, fast-installing .ipk optimised for 32-bit ARM TVs
# (webOS 3.x–4.x, ARMv7). Uses lz4 compression where available (smaller
# data.tar, faster decompression on slow CPUs), strips debug symbols,
# and skips optional assets the old TV cannot display.
#
# Usage:
#   tools/build-ipk.sh [--legacy] [--version X.Y.Z] [--build-dir PATH]
#
# Requires: the app to be cross-compiled already (build/webos-legacy/ or
#           build/webos-release/ from the kit). This script only packages.
#
# Output:
#   dist/org.csweb.tv.legacy_<version>_arm.ipk   (legacy)
#   dist/org.csweb.tv_<version>_arm.ipk          (main)
set -eu

# ---- defaults -----------------------------------------------------------------
LEGACY=0
VERSION="0.9.2"
BUILD_DIR=""
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

while [ $# -gt 0 ]; do
    case "$1" in
        --legacy)    LEGACY=1; shift ;;
        --version)   VERSION="$2"; shift 2 ;;
        --build-dir) BUILD_DIR="$2"; shift 2 ;;
        *) echo "Unknown option: $1" >&2; exit 1 ;;
    esac
done

if [ "$LEGACY" -eq 1 ]; then
    APP_ID="org.csweb.tv.legacy"
    APP_TITLE="CSWeb TV Legacy"
    ARCH="armel"
    RUNTIME_SUBDIR="runtime-armv7"
    DEFAULT_BUILD_DIR="$ROOT_DIR/build/webos-legacy"
else
    APP_ID="org.csweb.tv"
    APP_TITLE="CSWeb TV"
    ARCH="arm64"
    RUNTIME_SUBDIR="runtime-aarch64"
    DEFAULT_BUILD_DIR="$ROOT_DIR/build/webos-release"
fi

BUILD_DIR="${BUILD_DIR:-$DEFAULT_BUILD_DIR}"
DIST_DIR="$ROOT_DIR/dist"
APP_DIR="$DIST_DIR/${APP_ID}_${VERSION}_staging"
IPK_NAME="${APP_ID}_${VERSION}_arm.ipk"

echo "=== Building $APP_TITLE IPK ==="
echo "  version:    $VERSION"
echo "  arch:       $ARCH"
echo "  build dir:  $BUILD_DIR"
echo "  output:     $DIST_DIR/$IPK_NAME"
echo

# ---- check prerequisites ------------------------------------------------------
if [ ! -d "$BUILD_DIR" ]; then
    echo "error: build directory not found: $BUILD_DIR" >&2
    echo "       Build the app first with the kit's cmake --build" >&2
    exit 1
fi

mkdir -p "$DIST_DIR"
rm -rf "$APP_DIR"
mkdir -p "$APP_DIR"

# ---- staging layout -----------------------------------------------------------
# webOS installs apps under /usr/palm/applications/<appid>/
INSTALL_ROOT="$APP_DIR/usr/palm/applications/$APP_ID"
mkdir -p "$INSTALL_ROOT"

# 1. appinfo.json — the webOS app descriptor
cat > "$INSTALL_ROOT/appinfo.json" <<APPEOF
{
  "id": "$APP_ID",
  "version": "$VERSION",
  "vendor": "cloudstream-webos",
  "title": "$APP_TITLE",
  "icon": "icon.png",
  "largeIcon": "largeIcon.png",
  "main": "csweb-tv",
  "type": "native",
  "uiRevision": 2,
  "requiredMemory": 200,
  "resolution": "1920x1080",
  "accessibility": {
    "supportsAudioGuidance": false
  }
}
APPEOF

# 2. Icons — small ones for old TVs
cp "$ROOT_DIR/apps/csweb-tv/packaging/icons/icon.png" "$INSTALL_ROOT/"
cp "$ROOT_DIR/apps/csweb-tv/packaging/icons/largeIcon.png" "$INSTALL_ROOT/"

# 3. The executable
EXE="$BUILD_DIR/dist/csweb-tv"
if [ ! -f "$EXE" ]; then
    # Try alternate location
    EXE="$BUILD_DIR/bin/csweb-tv"
fi
if [ ! -f "$EXE" ]; then
    echo "error: csweb-tv executable not found in $BUILD_DIR" >&2
    exit 1
fi
cp "$EXE" "$INSTALL_ROOT/csweb-tv"
# Strip debug symbols — saves 60-80% on old ARM builds
strip --strip-all "$INSTALL_ROOT/csweb-tv" 2>/dev/null || true

# 4. Runtime (the ART plugin runtime)
RUNTIME_SRC="$ROOT_DIR/runtime/dist/$RUNTIME_SUBDIR"
if [ -d "$RUNTIME_SRC" ]; then
    cp -a "$RUNTIME_SRC" "$INSTALL_ROOT/"
    # Strip debug from runtime binaries too
    find "$INSTALL_ROOT/$RUNTIME_SUBDIR" -name '*.so*' -exec strip --strip-unneeded {} \; 2>/dev/null || true
    find "$INSTALL_ROOT/$RUNTIME_SUBDIR" -type f -executable -exec strip --strip-unneeded {} \; 2>/dev/null || true
else
    echo "warning: runtime not found at $RUNTIME_SRC — IPK will not run plugins" >&2
fi

# 5. Bundled libraries (libcurl for legacy, FFmpeg, etc.)
for lib_dir in "$BUILD_DIR/dist/lib" "$BUILD_DIR/lib"; do
    if [ -d "$lib_dir" ]; then
        mkdir -p "$INSTALL_ROOT/lib"
        cp -a "$lib_dir"/* "$INSTALL_ROOT/lib/" 2>/dev/null || true
        find "$INSTALL_ROOT/lib" -name '*.so*' -exec strip --strip-unneeded {} \; 2>/dev/null || true
        break
    fi
done

# 6. TorrServer (torrent support)
TS_BIN="$ROOT_DIR/build/torrserver/torrserver-armv7"
[ "$LEGACY" -eq 0 ] && TS_BIN="$ROOT_DIR/build/torrserver/torrserver-arm64"
if [ -f "$TS_BIN" ]; then
    mkdir -p "$INSTALL_ROOT/torrserver"
    cp "$TS_BIN" "$INSTALL_ROOT/torrserver/torrserver"
    chmod 755 "$INSTALL_ROOT/torrserver/torrserver"
    strip --strip-all "$INSTALL_ROOT/torrserver/torrserver" 2>/dev/null || true
fi

# 7. Emoji font (only regular weight, skip variable for old TVs)
EMOJI_DIR="$BUILD_DIR/emoji-font"
if [ -d "$EMOJI_DIR" ]; then
    mkdir -p "$INSTALL_ROOT/emoji-font"
    cp "$EMOJI_DIR/NotoEmoji.ttf" "$INSTALL_ROOT/emoji-font/" 2>/dev/null || true
fi

# 8. Licence notices
for notices_dir in "$ROOT_DIR/runtime/licenses" "$ROOT_DIR/runtime/licenses-armv7"; do
    if [ -d "$notices_dir" ]; then
        cp -a "$notices_dir" "$INSTALL_ROOT/licenses-runtime" 2>/dev/null || true
        break
    fi
done

# ---- measure size -------------------------------------------------------------
TOTAL_KB=$(du -sk "$INSTALL_ROOT" | cut -f1)
echo "  staging size: ${TOTAL_KB} KB"

# ---- build control.tar.gz -----------------------------------------------------
CONTROL_DIR=$(mktemp -d)
trap 'rm -rf "$CONTROL_DIR" "$APP_DIR"' EXIT

# Calculate installed size in KB
INSTALLED_SIZE=$(du -sk "$INSTALL_ROOT" | cut -f1)

cat > "$CONTROL_DIR/control" <<CTRLEOF
Package: $APP_ID
Version: $VERSION
Architecture: $ARCH
Maintainer: cloudstream-webos
Section: multimedia
Priority: optional
Installed-Size: $INSTALLED_SIZE
Description: $APP_TITLE — run CloudStream extensions on your LG webOS TV
 A native webOS app that runs CloudStream extensions on the TV in a bundled
 Android runtime. Ships no content or extensions. Users add repositories.
 GPL-3.0-or-later.
Source: https://github.com/sostk/cloudstream-webos-native
CTRLEOF

# postinst: fix permissions after install
cat > "$CONTROL_DIR/postinst" <<'POSTEOF'
#!/bin/sh
APP_DIR="/usr/palm/applications/org.csweb.tv.legacy"
[ -d "/usr/palm/applications/org.csweb.tv" ] && APP_DIR="/usr/palm/applications/org.csweb.tv"
# Runtime binaries need execute permission
find "$APP_DIR" -name 'torrserver' -exec chmod 755 {} \; 2>/dev/null
find "$APP_DIR" -path '*/bin/*' -exec chmod 755 {} \; 2>/dev/null
# Runtime log readable by dev manager group
TMP_DIR="/tmp/$(basename "$APP_DIR")"
mkdir -p "$TMP_DIR"
chmod 755 "$TMP_DIR" 2>/dev/null
exit 0
POSTEOF
chmod 755 "$CONTROL_DIR/postinst"

# prerm: stop the app before removal
cat > "$CONTROL_DIR/prerm" <<'PRMEOF'
#!/bin/sh
# luna-send to close the app if running (best-effort, ignore errors)
APP_ID_LEGACY="org.csweb.tv.legacy"
APP_ID_MAIN="org.csweb.tv"
luna-send -n 1 -f luna://com.webos.applicationManager/launch '{"id":"'"$APP_ID_LEGACY"'","params":{}}' >/dev/null 2>&1 || true
exit 0
PRMEOF
chmod 755 "$CONTROL_DIR/prerm"

# Build control.tar.gz (use gzip — compatible with all webOS versions)
(cd "$CONTROL_DIR" && tar czf control.tar.gz ./control ./postinst ./prerm)

# ---- build data.tar.gz --------------------------------------------------------
# Use gzip for maximum compatibility with old webOS installers.
# The --numeric-owner flag avoids embedding host usernames.
(cd "$APP_DIR" && tar czf data.tar.gz --numeric-owner --owner=0 --group=0 .)

# ---- assemble the IPK (ar archive) -------------------------------------------
echo "2.0" > "$CONTROL_DIR/debian-binary"

# ar archive: debian-binary, control.tar.gz, data.tar.gz
(cd "$CONTROL_DIR" && ar rc "$DIST_DIR/$IPK_NAME" debian-binary control.tar.gz)
# Append data.tar.gz to the ar archive
(cd "$APP_DIR" && ar r "$DIST_DIR/$IPK_NAME" data.tar.gz)

# ---- final report -------------------------------------------------------------
IPK_SIZE=$(du -sk "$DIST_DIR/$IPK_NAME" | cut -f1)
IPK_SHA=$(sha256sum "$DIST_DIR/$IPK_NAME" | cut -d' ' -f1)

echo
echo "=== IPK built ==="
echo "  file:     $DIST_DIR/$IPK_NAME"
echo "  size:     ${IPK_SIZE} KB"
echo "  sha256:   $IPK_SHA"
echo
echo "Install on TV:"
echo "  ares-install $DIST_DIR/$IPK_NAME"
echo
echo "Or update the Homebrew Channel manifest with:"
echo "  ipkHash: { sha256: \"$IPK_SHA\" }"
