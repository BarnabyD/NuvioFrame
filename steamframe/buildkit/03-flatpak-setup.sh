#!/usr/bin/env bash
#
# NuvioFrame Stage 2a: install the Flatpak build toolchain (user-level).
#
# Run this ON THE STEAM FRAME, from the repo root:
#   bash steamframe/buildkit/03-flatpak-setup.sh
#
# Installs into the per-user Flatpak installation only (no root, no sudo).
# The GNOME runtime/SDK supply webkit2gtk + the build environment; the Flatpak
# manifest itself compiles libmpv/libass/libplacebo from source at build time.

set -euo pipefail

command -v flatpak >/dev/null 2>&1 || { echo "flatpak not found." >&2; exit 1; }

echo "== Ensuring flathub remote (user) =="
flatpak remote-add --user --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo

echo "== Installing GNOME Platform/SDK 50 + Flatpak Builder (user, host arch) =="
flatpak install --user -y flathub \
  org.gnome.Platform//50 \
  org.gnome.Sdk//50 \
  org.flatpak.Builder

echo
echo "== Installed runtimes/tools: =="
flatpak list --user --columns=application,arch,branch 2>/dev/null \
  | grep -Ei 'gnome.(Platform|Sdk)|flatpak.Builder' | sed 's/^/  /'

echo
echo "Next: bash steamframe/buildkit/04-flatpak-build.sh"
