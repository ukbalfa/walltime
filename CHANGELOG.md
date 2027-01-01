# Changelog

All notable changes to Walltime are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and versions follow
[Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Fixed

- The clock no longer disappears behind the wallpaper when the wallpaper maps
  after the shell starts. Walltime draws on the shell's Bottom layer, above
  still and video wallpapers and below normal windows, so map order no longer
  decides whether it is visible.

## [1.0.0] - 2026-12-11

First public release of Walltime (`walltime.clock`), an Omarchy shell plugin
that draws a theme-aware clock on the desktop wallpaper layer.

### Added

- Bottom-right wallpaper-layer clock with 12-hour/24-hour formats, optional
  seconds, localized AM/PM labels, and Omarchy-localized digits, months, and
  weekday names.
- Theme or consistent-white color modes with optional drop shadow and
  vertical divider.
- Visibility controls for open windows on the active Hyprland workspace
  (show, dim, or hide), top-bar visibility, and all-monitors or
  primary-screen placement.
- Settings overlay summoned from the shell or IPC, with scale and margin
  controls. Settings persist in `desktop-clock.json` under the user's
  Omarchy config directory.
- IPC target `desktop-clock` for settings, format/theme toggles, visibility
  changes, and JSON status.
- English UI catalog with Omarchy's normal fallback for other languages.

### Notes

- Verified with Omarchy 4.6.1-1 and Quickshell 0.3.2 on Hyprland/Wayland.
- Walltime is an Omarchy shell plugin, not a standalone clock for
  non-Omarchy shells.
