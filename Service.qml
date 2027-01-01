import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons
import "ClockModel.js" as Model

Item {
  id: root

  property var shell: null
  property var manifest: null

  readonly property string home: Quickshell.env("HOME")
  readonly property string configHome: Quickshell.env("XDG_CONFIG_HOME")
  readonly property string configPath: Model.settingsPath(home, configHome)

  property var settings: Model.defaultSettings()
  property date currentDate: new Date()
  property int hyprRevision: 0
  property bool barHiddenFlag: false

  readonly property var shellBar: shell && shell.bar ? shell.bar : null
  readonly property bool needsBarHiddenProbe: Model.needsBarHiddenProbe(shellBar)
  readonly property bool isBarHidden: Model.barHiddenValue(shellBar, barHiddenFlag)

  readonly property var formatLocale: Qt.locale(Commons.I18n.formatLocale)
  readonly property int tickStepMs: settings.showSeconds ? 1000 : 60000

  function pluginId() {
    return (manifest && manifest.id) ? String(manifest.id) : "walltime.clock"
  }

  function localizedDigits(value) {
    return Model.localizeDigits(value, function(digit) {
      return Commons.I18n.formatNumber(digit)
    })
  }

  function probeBarHidden() {
    if (root.needsBarHiddenProbe && !barHiddenProbe.running)
      barHiddenProbe.running = true
  }

  function updateSettings(patch) {
    var next = Model.normalizeSettings(Object.assign({}, root.settings, patch || {}))
    root.settings = next
    settingsFile.setText(JSON.stringify(next, null, 2) + "\n")
  }

  function resetSettings() {
    var next = Model.defaultSettings()
    root.settings = next
    settingsFile.setText(JSON.stringify(next, null, 2) + "\n")
  }

  function openSettings() {
    if (root.shell && typeof root.shell.summon === "function")
      root.shell.summon(pluginId(), "{}")
  }

  function hasWindowsOnScreen(screenName, revision) {
    void revision
    var monitors = Hyprland.monitors.values
    var activeWsId = -1
    for (var i = 0; i < monitors.length; i++) {
      if (monitors[i] && monitors[i].name === screenName) {
        activeWsId = monitors[i].activeWorkspace ? monitors[i].activeWorkspace.id : -1
        break
      }
    }
    if (activeWsId < 0) return false

    var toplevels = Hyprland.toplevels.values
    for (var j = 0; j < toplevels.length; j++) {
      var tl = toplevels[j]
      if (!tl || !tl.workspace) continue
      if (tl.workspace.id !== activeWsId) continue
      var wsName = String(tl.workspace.name || "")
      if (wsName.indexOf("special:") === 0) continue
      return true
    }
    return false
  }

  function isPrimaryScreen(screen) {
    if (!screen) return false
    var focused = Hyprland.focusedMonitor
    if (Quickshell.screens.length > 0) return screen === Quickshell.screens[0]
    return focused && focused.name === screen.name
  }

  FileView {
    id: settingsFile
    path: root.configPath
    printErrors: false
    watchChanges: true
    onFileChanged: reload()
    onLoaded: {
      root.settings = Model.parseSettings(text())
    }
    onLoadFailed: {
      root.settings = Model.defaultSettings()
    }
  }

  Process {
    id: barHiddenProbe
    command: ["bash", "-c", "[[ -f \"$HOME/.local/state/omarchy/toggles/bar-off\" ]] && echo yes || echo no"]
    stdout: SplitParser {
      onRead: function(line) {
        root.barHiddenFlag = String(line).trim() === "yes"
      }
    }
  }

  Timer {
    interval: 2000
    running: root.needsBarHiddenProbe
    repeat: true
    onTriggered: root.probeBarHidden()
  }

  FileView {
    path: root.home + "/.local/state/omarchy/toggles"
    watchChanges: true
    printErrors: false
    onFileChanged: root.probeBarHidden()
  }

  Timer {
    id: clockTimer
    interval: Model.msUntilNextTick(Date.now(), root.tickStepMs)
    running: true
    repeat: false
    onTriggered: {
      root.currentDate = new Date()
      interval = Model.msUntilNextTick(Date.now(), root.tickStepMs)
      restart()
    }
  }

  onTickStepMsChanged: {
    clockTimer.interval = Model.msUntilNextTick(Date.now(), root.tickStepMs)
    clockTimer.restart()
  }

  Connections {
    target: Hyprland
    function onRawEvent(event) {
      var name = event ? String(event.name || "") : ""
      if (name === "workspace" || name === "workspacev2"
          || name === "openwindow" || name === "closewindow"
          || name === "movewindow" || name === "movewindowv2"
          || name === "focusedmon" || name === "activespecial") {
        Hyprland.refreshMonitors()
        Hyprland.refreshToplevels()
        root.hyprRevision += 1
      }
    }
  }

  IpcHandler {
    target: "desktop-clock"

    function settings(): string {
      root.openSettings()
      return "ok"
    }

    function toggleFormat(): string {
      root.updateSettings({ use24Hour: !root.settings.use24Hour })
      return root.settings.use24Hour ? "24h" : "12h"
    }

    function toggleThemeMode(): string {
      var next = root.settings.colorMode === "theme" ? "consistent" : "theme"
      root.updateSettings({ colorMode: next })
      return next
    }

    function setVisibility(mode: string): string {
      if (mode !== "empty" && mode !== "dim" && mode !== "always") return "invalid"
      root.updateSettings({ visibilityMode: mode })
      return mode
    }

    function status(): string {
      var screens = []
      for (var i = 0; i < Quickshell.screens.length; i++) {
        var sc = Quickshell.screens[i]
        screens.push({
          name: sc.name,
          hasWindows: root.hasWindowsOnScreen(sc.name, root.hyprRevision)
        })
      }
      return JSON.stringify({
        isBarHidden: root.isBarHidden,
        barHiddenFlag: root.barHiddenFlag,
        hideWhenBarVisible: root.settings.hideWhenBarVisible,
        visibilityMode: root.settings.visibilityMode,
        screens: screens
      })
    }
  }

  Variants {
    model: Quickshell.screens

    PanelWindow {
      id: clockWindow
      required property var modelData

      readonly property bool enabledForScreen: root.settings.monitorMode === "all" || root.isPrimaryScreen(modelData)
      readonly property bool hasWindows: root.hasWindowsOnScreen(modelData.name, root.hyprRevision)
      readonly property real targetOpacity: {
        if (!enabledForScreen) return 0.0
        if (root.settings.hideWhenBarVisible && !root.isBarHidden) return 0.0
        if (root.settings.visibilityMode === "always") return 1.0
        if (root.settings.visibilityMode === "dim") return hasWindows ? 0.18 : 1.0
        return hasWindows ? 0.0 : 1.0
      }

      readonly property real s: root.settings.scale
      readonly property bool useTheme: root.settings.colorMode === "theme"
      readonly property color primaryColor: useTheme ? Commons.Color.foreground : "#FFFFFF"
      readonly property color secondaryColor: useTheme
        ? Qt.rgba(Commons.Color.foreground.r, Commons.Color.foreground.g, Commons.Color.foreground.b, 0.78)
        : "#CCFFFFFF"
      readonly property color dividerColor: useTheme
        ? Commons.Color.accent
        : "#CCFFFFFF"

      screen: modelData
      visible: enabledForScreen
      color: "transparent"
      exclusionMode: ExclusionMode.Ignore
      WlrLayershell.namespace: "walltime"
      // Bottom, not Background: the wallpaper is a Background-layer surface
      // too, so within that layer the clock ends up under it whenever the
      // wallpaper maps second (a race at startup). Bottom is above the
      // wallpaper (still or OWE video) and below normal windows.
      WlrLayershell.layer: WlrLayer.Bottom
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

      anchors {
        bottom: true
        right: true
      }

      margins {
        bottom: root.settings.marginBottom
        right: root.settings.marginRight
      }

      implicitWidth: clockRoot.implicitWidth + Math.round(24 * s)
      implicitHeight: clockRoot.implicitHeight + Math.round(20 * s)

      // Completely click-through so desktop/wallpaper interactions are untouched.
      mask: Region {}

      Item {
        id: clockContainer
        anchors.fill: parent
        opacity: clockWindow.targetOpacity

        Behavior on opacity {
          NumberAnimation {
            duration: Style.duration(180)
            easing.type: Easing.OutCubic
          }
        }

        Item {
          id: clockRoot
          anchors.right: parent.right
          anchors.bottom: parent.bottom
          anchors.rightMargin: Math.round(12 * clockWindow.s)
          anchors.bottomMargin: Math.round(10 * clockWindow.s)
          implicitWidth: contentRow.implicitWidth
          implicitHeight: contentRow.implicitHeight

          layer.enabled: root.settings.showShadow
          layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: "#99000000"
            shadowBlur: 0.45
            shadowVerticalOffset: 2
            shadowHorizontalOffset: 0
          }

          Row {
            id: contentRow
            spacing: Math.round(14 * clockWindow.s)

            // Time + optional AM/PM indicator
            Row {
              spacing: Math.round(6 * clockWindow.s)
              anchors.verticalCenter: parent.verticalCenter

              Text {
                id: timeLabel
                textFormat: Text.PlainText
                text: root.localizedDigits(Model.formatTime(root.currentDate, root.settings.use24Hour, root.settings.showSeconds))
                color: clockWindow.primaryColor
                font.family: Style.font.family
                font.pixelSize: Math.round(64 * clockWindow.s)
                font.weight: Font.Bold
                anchors.verticalCenter: parent.verticalCenter
              }

              Text {
                visible: !root.settings.use24Hour
                textFormat: Text.PlainText
                text: Model.formatMeridiem(root.currentDate, root.formatLocale)
                color: clockWindow.secondaryColor
                font.family: Style.font.family
                font.pixelSize: Math.round(15 * clockWindow.s)
                font.weight: Font.DemiBold
                anchors.top: timeLabel.top
                anchors.topMargin: Math.round(10 * clockWindow.s)
              }
            }

            // Thin vertical divider
            Rectangle {
              visible: root.settings.showDivider
              width: Math.max(1, Math.round(2 * clockWindow.s))
              height: Math.round(52 * clockWindow.s)
              radius: width / 2
              color: clockWindow.dividerColor
              anchors.verticalCenter: parent.verticalCenter
            }

            // Stacked Month / Day / Weekday
            Column {
              spacing: Math.round(1 * clockWindow.s)
              anchors.verticalCenter: parent.verticalCenter

              Text {
                textFormat: Text.PlainText
                text: Model.formatMonth(root.currentDate, root.formatLocale)
                color: clockWindow.primaryColor
                font.family: Style.font.family
                font.pixelSize: Math.round(13 * clockWindow.s)
                font.weight: Font.Bold
                font.letterSpacing: 1.2
              }

              Text {
                textFormat: Text.PlainText
                text: root.localizedDigits(Model.formatDay(root.currentDate))
                color: clockWindow.primaryColor
                font.family: Style.font.family
                font.pixelSize: Math.round(22 * clockWindow.s)
                font.weight: Font.Bold
              }

              Text {
                textFormat: Text.PlainText
                text: Model.formatWeekday(root.currentDate, root.formatLocale)
                color: clockWindow.secondaryColor
                font.family: Style.font.family
                font.pixelSize: Math.round(12 * clockWindow.s)
                font.weight: Font.Medium
              }
            }
          }
        }
      }
    }
  }

  onNeedsBarHiddenProbeChanged: if (needsBarHiddenProbe) Qt.callLater(probeBarHidden)
  Component.onCompleted: probeBarHidden()
}
