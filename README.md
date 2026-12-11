# Walltime (`walltime.clock`)

A small, theme-aware clock drawn at the bottom-right of the desktop wallpaper. Walltime runs as an Omarchy shell service and keeps its settings in the user’s Omarchy config directory.

## Screenshot

<img src="assets/clock-on-desktop.jpg" alt="Walltime clock on the desktop wallpaper" width="720">

*Walltime on the desktop wallpaper, bottom-right.*

## Features

- 12-hour or 24-hour time, optional seconds, localized AM/PM labels, and Omarchy-localized digits, month, and weekday names.
- Theme colors or consistent white text with an optional shadow and divider.
- Show, dim, or hide the clock when windows are open on the active Hyprland workspace.
- Hide Walltime while the top bar is visible; use the shell bar API when available.
- Show on all monitors or the primary screen; adjust scale and margins from the settings overlay.
- Settings overlay summoned from the shell or IPC; settings persist across restarts.
- English UI catalog with Omarchy’s normal fallback behavior for languages without a plugin translation.

## Requirements

- Omarchy with third-party shell plugin support and the schema version 1 plugin manifest.
- A Wayland session running Hyprland; Walltime uses Quickshell layer-shell windows and Hyprland workspace/window state.
- Minimum verified release: Omarchy 4.6.1-1 with Quickshell 0.3.2. Earlier Omarchy releases are unverified; this plugin relies on the host plugin API, `Commons.Translations`, and the `OverlayWindow` RTL-mirroring behavior.

## Install

```bash
omarchy plugin add https://github.com/ukbalfa/walltime.git --enable
```

The manifest ID is `walltime.clock`. If it is installed but disabled:

```bash
omarchy plugin enable walltime.clock
```

Update or remove it with:

```bash
omarchy plugin update walltime.clock
omarchy plugin remove walltime.clock
```

Tagged versions are listed on the [GitHub Releases page](https://github.com/ukbalfa/walltime/releases). See [`CHANGELOG.md`](CHANGELOG.md) for release notes.

Plugins run as unsandboxed QML inside the long-lived Omarchy shell. Review and trust the source before enabling it.

## Settings

Open the settings overlay with either command:

```bash
omarchy-shell desktop-clock settings
omarchy-shell shell summon walltime.clock '{}'
```

<img src="assets/settings-overlay.png" alt="Walltime settings overlay" width="300">

*Walltime's settings overlay.*

Settings are saved to:

```text
${XDG_CONFIG_HOME:-$HOME/.config}/omarchy/desktop-clock.json
```

The first run uses these defaults; no settings file is required:

| Setting | Default | Options / range |
|---|---:|---|
| Color mode | `consistent` | `consistent`, `theme` |
| Time format | 12-hour | 12-hour or 24-hour |
| Show seconds | `false` | `true`, `false` |
| Hide while top bar is visible | `true` | `true`, `false` |
| When windows are open | `dim` | `empty`, `dim`, `always` |
| Monitors | `all` | `all`, `primary` |
| Scale | `1.0` | `0.7`–`1.5` |
| Right margin | `36` px | `0`–`160` px in the UI |
| Bottom margin | `28` px | `0`–`160` px in the UI |
| Drop shadow | `true` | `true`, `false` |
| Vertical divider | `true` | `true`, `false` |

The settings loader also bounds persisted margins to 200 px and scale to the range above. Unknown or invalid values fall back to defaults.

## IPC

The shell IPC target remains `desktop-clock`:

```bash
omarchy-shell desktop-clock settings
omarchy-shell desktop-clock toggleFormat
omarchy-shell desktop-clock toggleThemeMode
omarchy-shell desktop-clock setVisibility empty   # empty | dim | always
omarchy-shell desktop-clock status                # JSON status
```

`setVisibility` accepts only `empty`, `dim`, or `always`; invalid values return `invalid`. Format and theme toggles return the new value.

## Behavior and limitations

- “When Windows Are Open” checks mapped Hyprland toplevels on each monitor’s active workspace. Special workspaces are ignored.
- Walltime uses a wallpaper-layer surface and is click-through. Visibility settings also avoid visual bleed-through from windows with translucent backgrounds.
- The primary-screen choice follows Quickshell’s screen ordering. Multi-monitor layouts, workspace movement, bar-hidden behavior, suspend/resume, and mixed-DPI setups should be checked on the target machine.
- The plugin ships English strings only. Its settings labels fall back to English in other Omarchy languages until additional catalogs are added; date, time labels, and supported digits follow the active Omarchy locale.
- Walltime is not a standalone desktop clock for non-Omarchy shells.

## Development checks

From the repository root:

```bash
node --test tests/*.test.js
omarchy plugin validate .
tests/run-qml-harness.sh
```

The QML harness requires an active Wayland session. It runs a temporary Quickshell config with an isolated `XDG_CONFIG_HOME`, opens the settings overlay briefly, switches its temporary language file to Persian to check live RTL/fallback behavior, then exits. It does not install or enable Walltime in the user’s shell or edit the user’s shell settings. To capture just the settings card while the harness runs:

```bash
WALLTIME_HARNESS_CAPTURE=/tmp/walltime-settings.png \
  tests/run-qml-harness.sh
```

## License

MIT. See [`LICENSE`](LICENSE).
