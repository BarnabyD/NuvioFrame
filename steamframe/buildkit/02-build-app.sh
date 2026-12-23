#!/usr/bin/env bash
#
# NuvioFrame Stage 1b: compile the aarch64 app bundle + native player bridge
# inside the build container.
#
# Run this ON THE STEAM FRAME, from the repo root, AFTER 01-build-image.sh:
#   bash steamframe/buildkit/02-build-app.sh
#
# The repo is bind-mounted into the container; build outputs land back in the
# repo on /home. Gradle's caches live in a named volume so re-runs are fast.
# Target is the headless release distributable -- this is the "does it even
# compile for aarch64" milestone, before any GUI/VR work.

set -euo pipefail

IMAGE="nuvioframe-build"
CACHE_VOL="nuvioframe-gradle"
# Repo root = two levels up from this script (steamframe/buildkit/ -> repo).
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
GRADLE_TASK="${1:-:composeApp:createReleaseDistributable}"

command -v podman >/dev/null 2>&1 || { echo "podman not found on PATH." >&2; exit 1; }
podman image exists "$IMAGE" || { echo "Image '$IMAGE' missing. Run 01-build-image.sh first." >&2; exit 1; }

echo "== Repo:   $REPO"
echo "== Task:   $GRADLE_TASK"
echo "== Cache:  podman volume '$CACHE_VOL'"
echo

# --userns=keep-id keeps file ownership of build outputs sane for the host user.
podman run --rm -it \
  --userns=keep-id \
  -v "$REPO":/src \
  -v "$CACHE_VOL":/gradle-cache \
  -w /src \
  "$IMAGE" \
  bash -lc '
    set -e
    chmod +x ./gradlew
    # The generateRuntimeConfigs task requires local.properties to exist.
    # All runtime config keys default to empty, so a minimal file is fine
    # (it is gitignored / machine-specific, hence created here not committed).
    if [ ! -f local.properties ]; then
      printf "sdk.dir=%s\n" "${ANDROID_HOME:-/opt/android-sdk}" > local.properties
      echo "Created minimal local.properties (sdk.dir only)."
    fi
    ./gradlew --no-daemon --stacktrace "'"$GRADLE_TASK"'"
  '

echo
echo "== Done. If it succeeded, the aarch64 app bundle is under: =="
echo "   $REPO/composeApp/build/compose/binaries/main-release/app/Nuvio"
find "$REPO/composeApp/build/compose/binaries" -maxdepth 4 -name Nuvio -type d 2>/dev/null | sed 's/^/   /' || true
