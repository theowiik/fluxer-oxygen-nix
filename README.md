# fluxer-oxygen-nix

Unofficial Nix flake for [Fluxer Oxygen](https://fluxer.com/help/fluxer-oxygen) Canary, Fluxer's native Flutter desktop client.

> [!WARNING]
> Not ready for daily use.
> The app uses about 35% of a CPU core even when idle or hidden.
> See [Known issues](#known-issues).

| Version | Released |
| --- | --- |
| `2026.12.100-canary.3118` | 2026-12-06 |

The Linux build isn't officially released yet.
This flake wraps the AppImage from Fluxer's unlisted canary feed at `https://pkgs.fluxer.com/oxygen/canary/linux/x64/releases.canary.json`.
It's an alpha, so expect bugs.

- [Usage](#usage)
- [Fixes](#fixes)
- [Known issues](#known-issues)
- [Benchmark](#benchmark)
- [Updating](#updating)

## Usage

```sh
nix run github:theowiik/fluxer-oxygen-nix
```

## Fixes

- **NVIDIA:** with the NVIDIA EGL driver the UI renders 2x zoomed into the bottom-left corner.
  The wrapper forces Mesa and renders on the other GPU (`DRI_PRIME=1`).
  This assumes a hybrid setup such as an NVIDIA card plus an AMD or Intel iGPU.
- **Empty strip at the top:** on compositors without client-side decorations, such as niri with `prefer-no-csd`, GTK leaves a transparent strip above the app.
  The wrapper turns on the app's native title bar setting on first launch.
- **Desktop integration:** the app writes its own `.desktop` file pointing at the raw Nix store binary, which doesn't launch.
  The wrapper sets `FLATPAK_ID`, which makes the app skip that, its self-updater and autostart.
  The flake installs its own `.desktop` file instead.
- **Embedded web view:** `bubblewrap` and `xdg-dbus-proxy` are included so the WebKit sandbox works.
  Without them, sign-in and captcha open in the browser.

## Known issues

These are upstream bugs that the wrapper doesn't fix.

- **High idle CPU:** the app keeps rendering frames all the time, using about 35% of one core while idle.
  It does the same on a hidden workspace, so it doesn't stop rendering when the window isn't visible.
- **Ignores SIGTERM:** closing the window keeps the app in the tray, and `kill` doesn't stop it.
  `kill -9` works.
- **Writes through `mimeapps.list` symlinks:** the app resolves `~/.config/mimeapps.list` and writes to the target to register the `fluxer://` handler.
  On NixOS with Home Manager the target is read-only, so it only logs an error.
  If you symlink the file from a dotfiles repo, the app changes the file in your repo.
- **Small dark rectangle** in the top-left corner of the window.

## Benchmark

Measured for 30 seconds after startup, one app at a time, in the same channel.
RAM is PSS, so memory shared between processes is counted once.
CPU is a percentage of one core.

| App | CPU | RAM |
| --- | --- | --- |
| Electron desktop app | 0.5% | 1017 MB |
| Oxygen (visible) | 35% | 364 MB |
| Oxygen (hidden workspace) | 36% | 371 MB |

## Updating

Check the latest version in the feed above, then update `version` and `hash` in `flake.nix`.
