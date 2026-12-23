#!/usr/bin/env bash
#
# NuvioFrame Stage 1a: build the rootless-podman aarch64 build image.
#
# Run this ON THE STEAM FRAME (desktop mode -> Konsole), from the repo root:
#   bash steamframe/buildkit/01-build-image.sh
#
# It needs network (pulls ubuntu:24.04 + apt/JDK) and touches nothing outside
# podman's rootless storage under ~/.local/share/containers. No sudo, no root.

set -euo pipefail

IMAGE="nuvioframe-build"
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

command -v podman >/dev/null 2>&1 || { echo "podman not found on PATH." >&2; exit 1; }

echo "== Building image '$IMAGE' (first run downloads ~1-2 GB; be patient) =="
podman build -t "$IMAGE" -f "$HERE/Containerfile" "$HERE"

echo
echo "== Image built. Toolchain summary from inside it: =="
podman run --rm "$IMAGE" bash -lc 'java -version 2>&1 | head -1; echo "JAVA_HOME=$JAVA_HOME"'
echo
echo "Next: bash steamframe/buildkit/02-build-app.sh"
