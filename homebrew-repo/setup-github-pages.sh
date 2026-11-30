#!/bin/sh
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Quick setup: host your Homebrew Channel repo on GitHub Pages.
#
# This script:
#   1. Creates a new GitHub repo
#   2. Copies the Homebrew Channel JSON files into it
#   3. Enables GitHub Pages
#   4. Prints the URL to paste into the Homebrew Channel on your TV
#
# Requirements: gh CLI (https://cli.github.com/) logged in
#
# Usage:
#   ./setup-github-pages.sh <repo-name>
#
# Example:
#   ./setup-github-pages.sh my-tv-apps
set -eu

REPO_NAME="${1:-my-tv-apps}"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

echo "=== Setting up Homebrew Channel repo: $REPO_NAME ==="
echo

# Create a temp dir for the new repo
TMPDIR=$(mktemp -d)
trap 'rm -rf "$TMPDIR"' EXIT

# Copy the repo files
cp "$SCRIPT_DIR/repo.json" "$TMPDIR/"
cp "$SCRIPT_DIR/org.csweb.tv.json" "$TMPDIR/"
cp "$SCRIPT_DIR/org.csweb.tv.legacy.json" "$TMPDIR/"
cp "$SCRIPT_DIR/update-manifest.sh" "$TMPDIR/"
chmod +x "$TMPDIR/update-manifest.sh"

echo "# $REPO_NAME" > "$TMPDIR/README.md"
echo "" >> "$TMPDIR/README.md"
echo "Homebrew Channel repository for LG webOS TVs." >> "$TMPDIR/README.md"
echo "" >> "$TMPDIR/README.md"
echo "Add this URL in the Homebrew Channel:" >> "$TMPDIR/README.md"
echo '```' >> "$TMPDIR/README.md"

# Create the repo on GitHub
echo "Creating GitHub repo: $REPO_NAME ..."
gh repo create "$REPO_NAME" --public --clone --source="$TMPDIR" --push --description "Homebrew Channel repo for LG webOS TVs"

echo "Enabling GitHub Pages ..."
gh api "repos/$(gh repo view --json nameWithOwner -q .nameWithOwner)/pages" \
    -X POST \
    -f "build_type=workflow" 2>/dev/null || true

OWNER=$(gh repo view --json owner -q .owner.login)
URL="https://${OWNER}.github.io/${REPO_NAME}/repo.json"

echo "$URL" >> "$TMPDIR/README.md"
echo '```' >> "$TMPDIR/README.md"

cd "$TMPDIR"
git add -A && git commit -m "Initial Homebrew Channel repo" --allow-empty 2>/dev/null || true
git push 2>/dev/null || true

echo
echo "==========================================="
echo "  Your Homebrew Channel repo is ready!"
echo "==========================================="
echo
echo "  Repo URL (paste this in the Homebrew Channel on your TV):"
echo
echo "    $URL"
echo
echo "  Next steps:"
echo "    1. Download the .ipk files from:"
echo "       https://github.com/sostk/cloudstream-webos-native/releases"
echo "    2. Place them next to the JSON files in your repo:"
echo "       gh repo clone $OWNER/$REPO_NAME"
echo "       cd $REPO_NAME"
echo "       cp /path/to/org.csweb.tv_*_arm.ipk ."
echo "       ./update-manifest.sh org.csweb.tv.json org.csweb.tv_0.9.2_arm.ipk"
echo "       git add -A && git commit -m 'add ipk' && git push"
echo "    3. On your TV: Homebrew Channel → Settings → Add Repository"
echo "       Enter: $URL"
echo
