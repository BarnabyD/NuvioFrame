#!/usr/bin/env bash
#
# NuvioFrame environment diagnostic for the Steam Frame (SteamOS / aarch64).
#
# READ-ONLY: this script only inspects the system. It installs nothing,
# changes no settings, and touches no files outside of printing output.
#
# Usage (in Steam Frame desktop mode -> Konsole):
#   bash diagnose.sh
#
# It also writes the same report to ./nuvioframe-diag.txt so you can copy it
# back easily. Send me that output.

# Note: intentionally NOT using `set -e` -- several probes are expected to
# "fail" (missing tool / missing lib) and we want to keep going and report it.
set -u

OUT="nuvioframe-diag.txt"

# Mirror everything to both the terminal and the report file.
exec > >(tee "$OUT") 2>&1

have() { command -v "$1" >/dev/null 2>&1 && command -v "$1" || echo MISSING; }

echo "=============================================="
echo " NuvioFrame diagnostic"
echo " date: $(date 2>/dev/null)"
echo "=============================================="

echo
echo "## System"
echo "ARCH:   $(uname -m 2>/dev/null)"
echo "KERNEL: $(uname -r 2>/dev/null)"
if [ -r /etc/os-release ]; then
    # shellcheck disable=SC1091
    . /etc/os-release 2>/dev/null
    echo "OS:     ${PRETTY_NAME:-unknown}  (${VARIANT_ID:-?} / build ${BUILD_ID:-?})"
else
    echo "OS:     /etc/os-release not readable"
fi
echo "RDONLY: $(steamos-readonly status 2>/dev/null || echo 'n/a (not a steamos-readonly system)')"
echo "GLIBC:  $(ldd --version 2>/dev/null | head -1)"

echo
echo "## Toolchain / containers"
for t in distrobox toolbox podman docker flatpak pacman git gcc g++ clang cmake make pkg-config patchelf appimagetool java javac; do
    printf '  %-12s %s\n' "$t" "$(have "$t")"
done

echo
echo "## Java detail"
if command -v java >/dev/null 2>&1; then
    java -version 2>&1 | sed 's/^/  /'
else
    echo "  java: MISSING (Gradle can auto-provision JDK 25 via foojay if network allows)"
fi
echo "  JAVA_HOME=${JAVA_HOME:-<unset>}"

echo
echo "## Native libraries needed by the Linux player bridge (pkg-config)"
for p in mpv gtk+-3.0 webkit2gtk-4.1 webkit2gtk-4.0 x11 xcomposite xext gstreamer-1.0 gstreamer-plugins-base-1.0; do
    if pkg-config --exists "$p" 2>/dev/null; then
        printf '  %-26s %s\n' "$p" "$(pkg-config --modversion "$p" 2>/dev/null)"
    else
        printf '  %-26s %s\n' "$p" "MISSING"
    fi
done

echo
echo "## Flatpak runtimes (if flatpak present)"
if command -v flatpak >/dev/null 2>&1; then
    flatpak list --columns=application,branch 2>/dev/null | sed 's/^/  /' | head -40
else
    echo "  flatpak not installed"
fi

echo
echo "## Resources"
free -h 2>/dev/null | awk 'NR<=2{print "  "$0}'
echo "  disk(\$HOME): $(df -h "$HOME" 2>/dev/null | tail -1)"
echo "  disk(/):      $(df -h / 2>/dev/null | tail -1)"

echo
echo "## Display / session (for VR compositor / X11 embedding notes)"
echo "  XDG_SESSION_TYPE=${XDG_SESSION_TYPE:-<unset>}"
echo "  WAYLAND_DISPLAY=${WAYLAND_DISPLAY:-<unset>}"
echo "  DISPLAY=${DISPLAY:-<unset>}"
echo "  XDG_CURRENT_DESKTOP=${XDG_CURRENT_DESKTOP:-<unset>}"

echo
echo "=============================================="
echo " Done. Report saved to: $(pwd)/$OUT"
echo " Send me the contents of that file."
echo "=============================================="
