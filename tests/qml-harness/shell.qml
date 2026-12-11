import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons as Commons
import "clock_plugin" as DesktopClock
import "clock_plugin/ClockModel.js" as ClockModel

ShellRoot {
  id: root

  property int localeAttempts: 0

  function fail(message) {
    console.error("AUDIT_FAIL", message)
    Qt.quit()
  }

  function plainTextReport(item) {
    if (!item) return { count: 0, plain: true }
    var count = 0
    var plain = true
    if (typeof item.text === "string" && typeof item.textFormat === "number") {
      count += 1
      if (item.textFormat !== Text.PlainText) plain = false
    }
    var children = item.children || []
    for (var i = 0; i < children.length; i++) {
      var childReport = plainTextReport(children[i])
      count += childReport.count
      if (!childReport.plain) plain = false
    }
    return { count: count, plain: plain }
  }

  function findNamed(item, name) {
    if (!item) return null
    if (item.objectName === name) return item
    var children = item.children || []
    for (var i = 0; i < children.length; i++) {
      var found = findNamed(children[i], name)
      if (found) return found
    }
    return null
  }

  function findText(item, text) {
    if (!item) return null
    if (typeof item.text === "string" && item.text === text) return item
    var children = item.children || []
    for (var i = 0; i < children.length; i++) {
      var found = findText(children[i], text)
      if (found) return found
    }
    return null
  }

  function hasUntranslatedKey(item) {
    if (!item) return false
    if (typeof item.text === "string" && item.text.indexOf("clock.") === 0) return true
    var children = item.children || []
    for (var i = 0; i < children.length; i++)
      if (hasUntranslatedKey(children[i])) return true
    return false
  }

  function textItemsOverlap(first, second, coordinateRoot) {
    if (!first || !second) return true
    var a = first.mapToItem(coordinateRoot, 0, 0)
    var b = second.mapToItem(coordinateRoot, 0, 0)
    return a.x < b.x + second.width && b.x < a.x + first.width
      && a.y < b.y + second.height && b.y < a.y + first.height
  }

  function numericLabelsDoNotOverlap() {
    var pairs = Commons.I18n.language === "fa" ? [
      ["Scale", "۱۲۵%"],
      ["Right Margin", "۳۶ px"],
      ["Bottom Margin", "۲۸ px"],
    ] : [
      ["Scale", "125%"],
      ["Right Margin", "36 px"],
      ["Bottom Margin", "28 px"],
    ]
    for (var i = 0; i < pairs.length; i++) {
      var label = findText(settingsOverlay.contentItem, pairs[i][0])
      var value = findText(settingsOverlay.contentItem, pairs[i][1])
      if (textItemsOverlap(label, value, settingsOverlay.contentItem)) return false
    }
    return true
  }

  QtObject {
    id: barApi
    property bool barHidden: false
  }

  QtObject {
    id: shellApi
    property var bar: barApi
    property var service: null

    function serviceFor(pluginId) { return service }
    function summon(pluginId, payload) {}
    function hide(pluginId) {}
  }

  Commons.Translations {
    id: strings
    directory: Qt.resolvedUrl("clock_plugin/i18n")
  }

  DesktopClock.Service {
    id: clockService
    shell: shellApi
    manifest: ({ id: "walltime.clock" })
  }

  DesktopClock.SettingsOverlay {
    id: settingsOverlay
    shell: shellApi
    manifest: ({ id: "walltime.clock" })
  }

  FileView {
    id: languageFile
    path: Quickshell.env("WALLTIME_LANGUAGE_FILE")
    printErrors: false
  }

  Timer {
    interval: 100
    running: true
    repeat: false
    onTriggered: {
      shellApi.service = clockService
      var serviceManifest = clockService.manifest
      clockService.manifest = null
      var serviceFallbackId = clockService.pluginId()
      clockService.manifest = serviceManifest
      if (serviceFallbackId !== "walltime.clock") {
        root.fail("service fallback plugin ID is not walltime.clock")
        return
      }
      var overlayManifest = settingsOverlay.manifest
      settingsOverlay.manifest = null
      var overlayFallbackId = settingsOverlay._pluginId
      settingsOverlay.manifest = overlayManifest
      if (overlayFallbackId !== "walltime.clock") {
        root.fail("overlay fallback plugin ID is not walltime.clock")
        return
      }
      if (clockService.configPath !== Quickshell.env("WALLTIME_EXPECTED_SETTINGS")) {
        root.fail("settings path did not use the isolated XDG_CONFIG_HOME")
        return
      }
      if (clockService.settings.scale !== 1 || clockService.settings.showSeconds !== false) {
        root.fail("missing settings file did not load defaults")
        return
      }
      if (clockService.needsBarHiddenProbe || clockService.isBarHidden) {
        root.fail("shell bar API state was not selected")
        return
      }
      shellApi.bar.barHidden = true
      if (!clockService.isBarHidden) {
        root.fail("a live bar-hidden change to true was not observed")
        return
      }
      shellApi.bar.barHidden = false
      if (clockService.isBarHidden) {
        root.fail("a live bar-hidden change to false was not observed")
        return
      }
      shellApi.bar = null
      if (!clockService.needsBarHiddenProbe || clockService.isBarHidden !== clockService.barHiddenFlag) {
        root.fail("the filesystem fallback was not selected when the bar API disappeared")
        return
      }
      if (strings.t("clock.settings.title") !== "Desktop Clock") {
        root.fail("English translation catalog did not load")
        return
      }

      var textReport = root.plainTextReport(settingsOverlay.contentItem)
      if (!textReport.plain || textReport.count < 10) {
        root.fail("settings overlay text sinks were not all plain text (count=" + textReport.count + ")")
        return
      }

      clockService.updateSettings({ scale: 1.25, showSeconds: true })
      if (clockService.settings.scale !== 1.25 || clockService.settings.showSeconds !== true) {
        root.fail("non-default settings state did not apply")
        return
      }

      settingsOverlay.open("{}")
      initialOverlayTimer.start()
    }
  }

  Timer {
    id: initialOverlayTimer
    interval: 100
    repeat: true
    running: false
    onTriggered: {
      root.localeAttempts += 1
      if (!settingsOverlay.contentRevealed) {
        if (root.localeAttempts >= 30) root.fail("English settings overlay did not reveal")
        return
      }
      if (root.hasUntranslatedKey(settingsOverlay.contentItem)) {
        root.fail("an English catalog key is missing for a visible settings label")
        return
      }
      if (!root.numericLabelsDoNotOverlap()) {
        root.fail("LTR margin/scale labels overlap their numeric values")
        return
      }
      stop()
      root.localeAttempts = 0
      languageFile.setText("fa\n")
      localeTimer.start()
    }
  }

  Timer {
    id: localeTimer
    interval: 100
    repeat: true
    running: false
    onTriggered: {
      root.localeAttempts += 1
      if (Commons.I18n.language !== "fa") {
        if (root.localeAttempts >= 30) root.fail("language file change was not observed live")
        return
      }
      if (!settingsOverlay.contentItem.LayoutMirroring.enabled) {
        root.fail("OverlayWindow did not mirror the settings overlay for RTL")
        return
      }
      if (strings.t("clock.settings.title") !== "Desktop Clock") {
        root.fail("English fallback failed for an untranslated language")
        return
      }
      if (clockService.localizedDigits("12:04") !== "۱۲:۰۴") {
        root.fail("clock digits did not follow the active Omarchy language")
        return
      }

      var locale = Qt.locale(Commons.I18n.formatLocale)
      var localizedPm = ClockModel.formatMeridiem(new Date(2026, 0, 1, 13), locale)
      if (localizedPm !== locale.pmText) {
        root.fail("AM/PM label did not use the active Qt locale")
        return
      }
      if (settingsOverlay.contentRevealed && !root.numericLabelsDoNotOverlap()) {
        root.fail("RTL margin/scale labels overlap their numeric values")
        return
      }

      if (settingsOverlay.contentRevealed && Quickshell.env("WALLTIME_HARNESS_CAPTURE")) {
        var captureItem = root.findNamed(settingsOverlay.contentItem, "walltime-settings-card")
        if (!captureItem) {
          root.fail("settings card was not available for isolated visual capture")
          return
        }
        captureItem.grabToImage(function(result) {
          var capturePath = Quickshell.env("WALLTIME_HARNESS_CAPTURE")
          if (!result.saveToFile(capturePath)) {
            root.fail("could not save the requested overlay capture")
            return
          }
          console.log("AUDIT_CAPTURE_SAVED", capturePath)
          console.log("AUDIT_PASS", "settings, XDG path, plain text, live fa fallback/digits/meridiem, RTL, and visual capture")
          Qt.quit()
        })
        stop()
        return
      }

      if (settingsOverlay.contentRevealed) {
        console.log("AUDIT_PASS", "settings, XDG path, plain text, live fa fallback/digits/meridiem, and RTL")
        Qt.quit()
        return
      }
      if (root.localeAttempts >= 30) root.fail("settings overlay did not reveal")
    }
  }
}
