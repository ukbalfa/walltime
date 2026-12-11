#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PLUGIN_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
OMARCHY_PATH="${OMARCHY_PATH:-/usr/share/omarchy}"

if ! command -v quickshell >/dev/null 2>&1; then
  echo "run-qml-harness: quickshell is required" >&2
  exit 2
fi
if [[ -z ${WAYLAND_DISPLAY:-} ]]; then
  echo "run-qml-harness: run this check in a Wayland session (PanelWindow needs a compositor)" >&2
  exit 2
fi
if [[ ! -d "$OMARCHY_PATH/shell" ]]; then
  echo "run-qml-harness: OMARCHY_PATH does not contain shell/: $OMARCHY_PATH" >&2
  exit 2
fi

WORK="$(mktemp -d "${TMPDIR:-/tmp}/walltime-qml-harness.XXXXXX")"
trap 'rm -rf -- "$WORK"' EXIT
CONFIG_DIR="$WORK/config"
XDG_CONFIG_HOME="$WORK/xdg"
mkdir -p "$CONFIG_DIR" "$XDG_CONFIG_HOME/omarchy"
printf 'en\n' > "$WORK/language"

for item in "$OMARCHY_PATH"/shell/*; do
  [[ $(basename "$item") == shell.qml ]] && continue
  ln -s "$item" "$CONFIG_DIR/$(basename "$item")"
done
cp -a "$PLUGIN_DIR" "$CONFIG_DIR/clock_plugin"
cp "$SCRIPT_DIR/qml-harness/shell.qml" "$CONFIG_DIR/shell.qml"

export OMARCHY_PATH
export XDG_CONFIG_HOME
export OMARCHY_LANGUAGE_FILE="$WORK/language"
export WALLTIME_LANGUAGE_FILE="$WORK/language"
export WALLTIME_EXPECTED_SETTINGS="$XDG_CONFIG_HOME/omarchy/desktop-clock.json"
if [[ -n ${WALLTIME_HARNESS_CAPTURE:-} ]]; then
  export WALLTIME_HARNESS_CAPTURE
fi

LOG="$WORK/quickshell.log"
set +e
QT_QPA_PLATFORMTHEME= QT_STYLE_OVERRIDE= timeout 20s quickshell -p "$CONFIG_DIR" --no-color > "$LOG" 2>&1
status=$?
set -e
cat "$LOG"
if (( status != 0 )); then
  echo "run-qml-harness: quickshell exited with status $status" >&2
  exit "$status"
fi
if grep -q "AUDIT_FAIL" "$LOG"; then
  echo "run-qml-harness: QML harness reported a failed assertion" >&2
  exit 1
fi
if ! grep -q "AUDIT_PASS" "$LOG"; then
  echo "run-qml-harness: QML harness did not finish its checks" >&2
  exit 1
fi
if grep -E ' (WARN|ERROR)' "$LOG" | grep -E '(clock_plugin|desktop-clock\.json|SettingsOverlay\.qml|Service\.qml)'; then
  echo "run-qml-harness: plugin-originated QML warnings/errors found" >&2
  exit 1
fi

echo "run-qml-harness: PASS (isolated XDG config; no user shell settings changed)"
