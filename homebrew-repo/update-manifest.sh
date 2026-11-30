#!/bin/sh
# SPDX-License-Identifier: GPL-3.0-or-later
# Update a Homebrew Channel repo manifest with a new IPK's SHA-256.
#
# Usage:
#   ./update-manifest.sh <manifest.json> <new.ipk>
#
# Example:
#   ./update-manifest.sh org.csweb.tv.json org.csweb.tv_0.9.2_arm.ipk
#
# This replaces the ipkUrl filename and the ipkHash.sha256 in the manifest.
set -eu

if [ $# -lt 2 ]; then
    echo "Usage: $0 <manifest.json> <new.ipk>" >&2
    exit 1
fi

MANIFEST="$1"
IPK="$2"

if [ ! -f "$MANIFEST" ]; then echo "error: $MANIFEST not found" >&2; exit 1; fi
if [ ! -f "$IPK" ];      then echo "error: $IPK not found" >&2; exit 1; fi

IPK_NAME=$(basename "$IPK")
SHA=$(sha256sum "$IPK" | cut -d' ' -f1)
VERSION=$(echo "$IPK_NAME" | sed 's/.*_\([0-9]*\.[0-9]*\.[0-9]*\)_.*/\1/')

echo "Updating $MANIFEST:"
echo "  version: $VERSION"
echo "  ipkUrl:  $IPK_NAME"
echo "  sha256:  $SHA"

# Update the manifest in-place (requires python3 + jq or just python3)
python3 - "$MANIFEST" "$VERSION" "$IPK_NAME" "$SHA" <<'EOF'
import json, sys

path, version, ipk_url, sha = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4]

with open(path) as f:
    m = json.load(f)

m["version"] = version
m["ipkUrl"] = ipk_url
m["ipkHash"] = {"sha256": sha}

with open(path, "w") as f:
    json.dump(m, f, indent=2)
    f.write("\n")

print(f"  ✓ {path} updated")
EOF
