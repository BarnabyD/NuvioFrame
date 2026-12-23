# NuvioFrame build kit (Steam Frame / SteamOS aarch64)

Goal: build a **native aarch64** Nuvio for the Steam Frame without touching the
headset's locked root filesystem. We build inside a **rootless podman**
container (Ubuntu 24.04) that mirrors upstream NuvioDesktop's own Linux CI
dependencies, then (later stage) package the result as an aarch64 Flatpak.

## Why a container
The Frame's root FS is read-only for the user and `sudo` needs a password;
SteamOS updates would wipe host installs anyway. `podman` runs rootless, lives
on `/home` (persists across OS updates), and gives us JDK 25 + `libmpv` +
`webkit2gtk-4.1` + the C/C++ toolchain cleanly. See
`../nuvioframe-diag.txt` / `../nuvioframe-buildpath.txt` for the probe results
this is based on.

## Prerequisites on the Frame
- Desktop mode, Konsole, network.
- This repo cloned to `/home` (a plain clone is fine — the Linux desktop build
  does **not** need the `MPVKit` / `quickjs-kt` / `libass-android` submodules):

  ```bash
  cd ~
  git clone -b steamframe <your-fork-url> NuvioFrame
  cd NuvioFrame
  ```

## Stages
```bash
# 1a. Build the aarch64 build image (first run pulls ~1-2 GB)
bash steamframe/buildkit/01-build-image.sh

# 1b. Compile the aarch64 app bundle + native player bridge (headless)
bash steamframe/buildkit/02-build-app.sh
# -> composeApp/build/compose/binaries/main-release/app/Nuvio
```

`02-build-app.sh` takes an optional Gradle task argument (default
`:composeApp:createReleaseDistributable`), e.g.:
```bash
bash steamframe/buildkit/02-build-app.sh :composeApp:packageReleaseDeb
```

## Notes
- The image bundles a **headless Android SDK** (platform `android-37` +
  platform-tools). This is only because the shared `:composeApp` module and
  `:androidApp` declare Android targets, so Gradle needs an SDK to *configure*
  the build. Our desktop task never runs `aapt2`/`d8`/NDK (x86_64-only tools
  that wouldn't run on aarch64 anyway).

## Next stages (not yet written — pending Stage 1 success)
- **Stage 2:** package the bundle as an aarch64 Flatpak (`flatpak-builder`,
  reusing upstream's `scripts/linux/nuvio-flatpak.yml`) and run it with proper
  GPU/Wayland passthrough.
- **Stage 3:** Steam Frame adaptations — 10-foot / controller navigation and
  launching as a 2D panel in the VR compositor.
