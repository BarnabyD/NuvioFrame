#!/usr/bin/env bash
#
# NuvioFrame build-path probe for Steam Frame (SteamOS / aarch64).
#
# READ-ONLY: inspects only. It does NOT install packages, does NOT modify the
# system, and does NOT launch any GUI app. The only privileged thing it tries
# is a non-interactive `sudo -n` capability check, which prompts for nothing.
#
# Usage (Steam Frame desktop mode -> Konsole):
#   bash probe-build-path.sh
#
# Writes the report to ./nuvioframe-buildpath.txt as well.

set -u
OUT="nuvioframe-buildpath.txt"
exec > >(tee "$OUT") 2>&1

echo "=============================================="
echo " NuvioFrame build-path probe   ($(date 2>/dev/null))"
echo "=============================================="

echo
echo "## Identity / privilege"
echo "  whoami:   $(whoami 2>/dev/null)"
echo "  id:       $(id 2>/dev/null)"
if sudo -n true 2>/dev/null; then
    echo "  sudo -n:  OK (passwordless sudo available)"
else
    echo "  sudo -n:  NO (sudo needs a password or is unavailable)"
fi

echo
echo "## Root filesystem writability (decides host-build vs sandbox-build)"
for d in / /usr /usr/lib /etc /var/lib/pacman; do
    if [ -w "$d" ]; then w="writable-by-me"; else w="not-writable-by-me"; fi
    printf '  %-16s %s\n' "$d" "$w"
done
# Is / mounted read-only at the mount level?
echo -n "  / mount flags: "; (findmnt -no OPTIONS / 2>/dev/null || awk '$2=="/"{print $4}' /proc/mounts 2>/dev/null | head -1)

echo
echo "## pacman state (only relevant if root is writable)"
echo "  pacman version: $(pacman --version 2>/dev/null | head -1)"
if [ -d /var/lib/pacman/sync ]; then
    echo "  sync DBs present: $(ls /var/lib/pacman/sync/*.db 2>/dev/null | wc -l)"
else
    echo "  sync DBs: none (pacman -Sy never run)"
fi
echo "  keyring dir: $( [ -d /etc/pacman.d/gnupg ] && echo present || echo MISSING )"
# Does pacman already know these packages locally (no network/sync)?
for p in jdk-openjdk jre-openjdk mpv libmpv webkit2gtk-4.1 webkitgtk-6.0; do
    v="$(pacman -Si "$p" 2>/dev/null | awk -F': *' '/^Version/{print $2; exit}')"
    printf '  %-18s %s\n' "$p" "${v:-not-in-synced-db}"
done

echo
echo "## Flatpak build tooling (the immutable-safe path)"
echo "  flatpak-builder (host bin): $(command -v flatpak-builder 2>/dev/null || echo MISSING)"
echo "  installed flatpak refs of interest:"
flatpak list --columns=application,arch,branch 2>/dev/null \
  | grep -Ei 'gnome.Sdk|gnome.Platform|flatpak.Builder|freedesktop.Sdk|openjdk|nuvio|stremio' \
  | sed 's/^/    /'
echo "  remotes:"
flatpak remotes --columns=name,url 2>/dev/null | sed 's/^/    /'

echo
echo "## Already-installed Nuvio flatpak details (is it really aarch64?)"
flatpak info com.nuvio.media.desktop 2>/dev/null | grep -Ei '^ *(ID|Ref|Arch|Branch|Version|Runtime|Installed):' | sed 's/^/  /' \
  || echo "  com.nuvio.media.desktop: not installed / no info"

echo
echo "## SDK openjdk extensions available (for sandbox builds)"
echo "  (checking what the GNOME/freedesktop SDK can provide as a JDK)"
flatpak remote-ls flathub 2>/dev/null | grep -Ei 'Sdk.Extension.openjdk' | sed 's/^/  /' | head -20 \
  || echo "  could not query flathub (offline?)"

echo
echo "=============================================="
echo " Done -> $(pwd)/$OUT"
echo
echo " MANUAL TEST (run yourself, not in this script):"
echo "   flatpak run com.nuvio.media.desktop"
echo " ...and tell me whether the Nuvio window actually opens and plays."
echo "=============================================="
