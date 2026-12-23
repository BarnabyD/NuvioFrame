#!/usr/bin/env bash
#
# NuvioFrame Stage 2b: package the aarch64 app bundle as a Flatpak and install
# it for running on the Steam Frame.
#
# Run this ON THE STEAM FRAME, from the repo root, AFTER:
#   - 02-build-app.sh  (produces the app bundle)
#   - 03-flatpak-setup.sh  (installs runtimes + org.flatpak.Builder)
#
#   bash steamframe/buildkit/04-flatpak-build.sh
#
# Mirrors upstream's CI flatpak step (scripts/linux/nuvio-flatpak.yml), which
# builds its own libmpv/libass/libplacebo and gets webkit2gtk from the GNOME
# SDK. Builds into a local repo, then installs from it (per-user).

set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$REPO"

APP_ID="com.nuvio.media.desktop"
BUNDLE_BASE="composeApp/build/compose/binaries/main-release/app/Nuvio"

# jpackage sometimes nests as app/Nuvio/Nuvio -- detect the real bundle root.
APP_ROOT="$BUNDLE_BASE"
if [ -x "$BUNDLE_BASE/Nuvio/bin/Nuvio" ] || [ -x "$BUNDLE_BASE/Nuvio/bin/nuvio" ]; then
  APP_ROOT="$BUNDLE_BASE/Nuvio"
fi
if [ ! -x "$APP_ROOT/bin/Nuvio" ] && [ ! -x "$APP_ROOT/bin/nuvio" ]; then
  echo "App bundle not found under $REPO/$BUNDLE_BASE -- run 02-build-app.sh first." >&2
  exit 1
fi
echo "== App bundle: $APP_ROOT"
file "$APP_ROOT"/bin/* 2>/dev/null | sed 's/^/   /' || true

# --- Assemble the flatpak build inputs (as upstream CI does) ---
rm -rf flatpak && mkdir -p flatpak
cp scripts/linux/nuvio-launcher.sh            flatpak/
cp scripts/linux/linux-shortcut-definition.sh flatpak/
cp scripts/linux/com.nuvio.media.desktop.metainfo.xml flatpak/
cp scripts/linux/nuvio-flatpak.yml            flatpak/
chmod +x flatpak/nuvio-launcher.sh

REL_VERSION="$(date -u +%Y.%m.%d)"
REL_DATE="$(date -u +%F)"
sed -i "s|version=\"0.0.0\"|version=\"${REL_VERSION}\"|" flatpak/com.nuvio.media.desktop.metainfo.xml
sed -i "s|date=\"1970-01-01\"|date=\"${REL_DATE}\"|"     flatpak/com.nuvio.media.desktop.metainfo.xml

# The manifest's `path: ${app_root}` is resolved relative to the manifest dir
# (flatpak/). Point it at the bundle with a manifest-relative path.
APP_ROOT_REL="$(realpath --relative-to="$REPO/flatpak" "$REPO/$APP_ROOT")"
sed -i "s|\${app_root}|${APP_ROOT_REL}|g" flatpak/nuvio-flatpak.yml
echo "== app_root in manifest -> $APP_ROOT_REL"

# --- Build (compiles libmpv etc. from source; needs network; takes a while) ---
echo "== Running flatpak-builder (org.flatpak.Builder) =="
flatpak run org.flatpak.Builder \
  --force-clean \
  --repo=flatpak-repo \
  flatpak-build \
  flatpak/nuvio-flatpak.yml

# --- Install from the freshly built local repo (per-user) ---
echo "== Installing $APP_ID from local repo (user) =="
# Remove any previous install of this id (e.g. the broken x86_64 one) first.
flatpak uninstall --user -y "$APP_ID" >/dev/null 2>&1 || true
flatpak remote-add --user --if-not-exists --no-gpg-verify nuvio-local "$REPO/flatpak-repo"
flatpak update --user --appstream nuvio-local >/dev/null 2>&1 || true
flatpak install --user -y --reinstall nuvio-local "$APP_ID"

echo
echo "== Done. Run it with: =="
echo "   flatpak run $APP_ID"
echo "== Verify it is aarch64: =="
flatpak info --user "$APP_ID" 2>/dev/null | grep -Ei '^ *(Ref|Arch|Branch|Runtime):' | sed 's/^/   /' || true
