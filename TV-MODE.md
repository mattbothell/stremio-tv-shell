# Stremio TV — Windows shell

A community fork of [stremio-shell-ng](https://github.com/Stremio/stremio-shell-ng) for a Windows PC
used as a TV streaming box. Pair it with the TV-mode web UI from the `stremio-tv-web` fork.

## What is different from upstream

| Change | Where |
| --- | --- |
| Opens **fullscreen** by default (`--windowed` to opt out; F11 or the tray still toggle it) | `src/stremio_app/app.rs`, `src/main.rs` |
| Loads the **TV-mode web UI** (remote navigation + on-screen keyboard) | `WEB_ENDPOINT` in `src/stremio_app/constants.rs` (override with `--webui-url`) |
| Named **Stremio TV**, own single-instance pipe and installer id, so it installs next to official Stremio | `constants.rs`, `setup/Stremio.iss` |
| Installer option: **start when Windows starts** | `setup/Stremio.iss` (`autostart` task) |
| Streaming server also accepts the TV web UI (`https://mattbothell.github.io`); without this nothing streams. Re-apply after updating `server.js` from upstream | `server.js` (origin check) |
| Official auto-updater **disabled** (it would replace the fork with official Stremio) | `app.rs` updater thread |

Everything else — add-ons, subtitles (including native ASS through mpv), the streaming server,
torrent/magnet handling, Discord presence, external players — is unchanged from upstream.

## Building

There is no Rust toolchain needed on your own machine: run the **Stremio TV installer** workflow
from the GitHub Actions tab (or push a `tv-v*` tag). It builds `StremioTVSetup-<version>_x64.exe`
on a Windows runner. The installer is unsigned, so Windows SmartScreen will ask once ("More info →
Run anyway").

Local build on Windows: `cargo build --release --target x86_64-pc-windows-msvc`, unzip
`libmpv-2_x64.zip` into the repository root, then compile `setup\Stremio.iss` with Inno Setup 6.

## Remote

Any remote that acts as a keyboard works (FLIRC, MCE/IR receivers, air mice). Map the buttons to:
arrows → arrow keys, OK → Enter, Back → Escape (or Backspace / Browser Back), Play/Pause → Media
Play/Pause. In the player, Left/Right seek, Up/Down show the controls, OK plays/pauses.

## License

GPL-3.0, like upstream: anyone given a build must also be able to get this source. Stremio is a trademark of Smart Code OOD; this fork is not affiliated with them.
