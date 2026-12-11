import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "ClockModel.js" as Model

OverlayWindow {
  id: root

  property string omarchyPath: Quickshell.env("OMARCHY_PATH")
  property var shell: null
  property var manifest: null
  property bool opened: false

  readonly property string _pluginId: (manifest && manifest.id) ? String(manifest.id) : "walltime.clock"
  readonly property var clockService: (shell && typeof shell.serviceFor === "function")
    ? shell.serviceFor(_pluginId)
    : null
  readonly property var settings: clockService ? clockService.settings : Model.defaultSettings()

  Commons.Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  shown: opened
  shownLayer: WlrLayer.Overlay
  shownKeyboardFocus: WlrKeyboardFocus.Exclusive

  function open(payloadJson) {
    opened = true
    Qt.callLater(function() { hideBarToggle.forceActiveFocus() })
  }

  function close() {
    opened = false
  }

  function dismiss() {
    opened = false
    if (shell && typeof shell.hide === "function")
      shell.hide(_pluginId)
  }

  function patch(obj) {
    if (clockService && typeof clockService.updateSettings === "function")
      clockService.updateSettings(obj)
  }

  // Backdrop scrim
  Rectangle {
    anchors.fill: parent
    color: Commons.Color.menu.scrim
    opacity: root.contentRevealed ? 1 : 0
    Behavior on opacity {
      NumberAnimation { duration: Style.duration(150); easing.type: Easing.OutCubic }
    }

    MouseArea {
      anchors.fill: parent
      onClicked: root.dismiss()
    }
  }

  // Centered settings card
  BorderSurface {
    id: card
    objectName: "walltime-settings-card"
    anchors.centerIn: parent
    width: Math.min(Style.space(520), parent.width - Style.gapsOut * 2)
    height: Math.min(contentCol.implicitHeight + Style.spacing.panelPadding * 2, parent.height - Style.gapsOut * 2)
    radius: Style.cornerRadius
    color: Commons.Color.menu.background
    borderSpec: Border.surfaceSpec("menu", "border", Commons.Color.menu.border, Math.max(1, Style.space(2)))

    focus: true
    Keys.onEscapePressed: root.dismiss()

    opacity: root.contentRevealed ? 1 : 0
    scale: root.contentRevealed ? 1 : 0.96
    Behavior on opacity {
      NumberAnimation { duration: Style.duration(180); easing.type: Easing.OutCubic }
    }
    Behavior on scale {
      NumberAnimation { duration: Style.duration(180); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut }
    }

    MouseArea {
      anchors.fill: parent
    }

    Flickable {
      anchors.fill: parent
      anchors.margins: Style.spacing.panelPadding
      contentWidth: width
      contentHeight: contentCol.implicitHeight
      clip: true
      boundsBehavior: Flickable.StopAtBounds

      Column {
        id: contentCol
        width: parent.width
        spacing: Style.spacing.md

        // Header
        Row {
          width: parent.width
          spacing: Style.spacing.sm

          Column {
            width: parent.width - resetBtn.width - closeBtn.width - parent.spacing * 2
            spacing: 2
            anchors.verticalCenter: parent.verticalCenter

            Text {
              textFormat: Text.PlainText
              text: strings.t("clock.settings.title")
              color: Commons.Color.menu.text
              font.family: Style.font.family
              font.pixelSize: Style.font.title
              font.bold: true
            }

            Text {
              textFormat: Text.PlainText
              text: strings.t("clock.settings.subtitle")
              color: Qt.rgba(Commons.Color.menu.text.r, Commons.Color.menu.text.g, Commons.Color.menu.text.b, 0.65)
              font.family: Style.font.family
              font.pixelSize: Style.font.caption
            }
          }

          Button {
            id: resetBtn
            text: strings.t("clock.actions.reset")
            anchors.verticalCenter: parent.verticalCenter
            onClicked: {
              if (root.clockService && typeof root.clockService.resetSettings === "function")
                root.clockService.resetSettings()
            }
          }

          Button {
            id: closeBtn
            text: strings.t("clock.actions.done")
            anchors.verticalCenter: parent.verticalCenter
            onClicked: root.dismiss()
          }
        }

        PanelSeparator {}

        // Section: Visibility
        PanelSectionHeader {
          width: parent.width
          text: strings.t("clock.sections.visibility")
        }

        Toggle {
          id: hideBarToggle
          width: parent.width
          label: strings.t("clock.visibility.hideWhenBarVisible")
          description: strings.t("clock.visibility.hideWhenBarVisibleDescription")
          checked: root.settings.hideWhenBarVisible
          onClicked: root.patch({ hideWhenBarVisible: !root.settings.hideWhenBarVisible })
        }

        Column {
          width: parent.width
          spacing: Style.spacing.xs

          Text {
            textFormat: Text.PlainText
            text: strings.t("clock.visibility.openWindows")
            color: Commons.Color.menu.text
            font.family: Style.font.family
            font.pixelSize: Style.font.subtitle
            font.bold: true
          }

          ButtonGroup {
            width: parent.width
            value: root.settings.visibilityMode
            options: [
              { value: "always", label: strings.t("clock.visibility.show") },
              { value: "dim", label: strings.t("clock.visibility.dim") },
              { value: "empty", label: strings.t("clock.visibility.hide") }
            ]
            onChanged: function(v) { root.patch({ visibilityMode: v }) }
          }
        }

        Column {
          width: parent.width
          spacing: Style.spacing.xs

          Text {
            textFormat: Text.PlainText
            text: strings.t("clock.sections.monitors")
            color: Commons.Color.menu.text
            font.family: Style.font.family
            font.pixelSize: Style.font.subtitle
            font.bold: true
          }

          ButtonGroup {
            width: parent.width
            value: root.settings.monitorMode
            options: [
              { value: "all", label: strings.t("clock.monitors.all") },
              { value: "primary", label: strings.t("clock.monitors.primary") }
            ]
            onChanged: function(v) { root.patch({ monitorMode: v }) }
          }
        }

        PanelSeparator {}

        // Section: Appearance
        PanelSectionHeader {
          width: parent.width
          text: strings.t("clock.sections.appearance")
        }

        Column {
          width: parent.width
          spacing: Style.spacing.xs

          Text {
            textFormat: Text.PlainText
            text: strings.t("clock.appearance.colorMode")
            color: Commons.Color.menu.text
            font.family: Style.font.family
            font.pixelSize: Style.font.subtitle
            font.bold: true
          }

          ButtonGroup {
            width: parent.width
            value: root.settings.colorMode
            options: [
              { value: "consistent", label: strings.t("clock.colorMode.consistent") },
              { value: "theme", label: strings.t("clock.colorMode.theme") }
            ]
            onChanged: function(v) { root.patch({ colorMode: v }) }
          }
        }

        Toggle {
          width: parent.width
          label: strings.t("clock.time.twentyFourHour")
          description: strings.t("clock.time.twentyFourHourDescription")
          checked: root.settings.use24Hour
          onClicked: root.patch({ use24Hour: !root.settings.use24Hour })
        }

        Toggle {
          width: parent.width
          label: strings.t("clock.time.showSeconds")
          description: strings.t("clock.time.showSecondsDescription")
          checked: root.settings.showSeconds
          onClicked: root.patch({ showSeconds: !root.settings.showSeconds })
        }

        Toggle {
          width: parent.width
          label: strings.t("clock.appearance.dropShadow")
          description: strings.t("clock.appearance.dropShadowDescription")
          checked: root.settings.showShadow
          onClicked: root.patch({ showShadow: !root.settings.showShadow })
        }

        Toggle {
          width: parent.width
          label: strings.t("clock.appearance.verticalDivider")
          description: strings.t("clock.appearance.verticalDividerDescription")
          checked: root.settings.showDivider
          onClicked: root.patch({ showDivider: !root.settings.showDivider })
        }

        PanelSeparator {}

        // Section: Size & Position
        PanelSectionHeader {
          width: parent.width
          text: strings.t("clock.sections.sizePosition")
        }

        Column {
          width: parent.width
          spacing: Style.spacing.xs

          Row {
            width: parent.width
            spacing: 0

            Text {
              id: scaleLbl
              textFormat: Text.PlainText
              text: strings.t("clock.scale")
              color: Commons.Color.menu.text
              font.family: Style.font.family
              font.pixelSize: Style.font.subtitle
              font.bold: true
            }

            Item {
              width: Math.max(0, parent.width - scaleLbl.implicitWidth - scaleValue.implicitWidth)
              height: Math.max(scaleLbl.implicitHeight, scaleValue.implicitHeight)
            }

            Text {
              id: scaleValue
              textFormat: Text.PlainText
              text: strings.t("clock.units.percent").arg(Commons.I18n.formatNumber(Math.round(root.settings.scale * 100)))
              color: Commons.Color.accent
              font.family: Style.font.family
              font.pixelSize: Style.font.subtitle
              font.bold: true
            }
          }

          PanelSlider {
            width: parent.width
            minimum: 0.7
            maximum: 1.5
            step: 0.05
            value: root.settings.scale
            onMoved: function(v) { root.patch({ scale: v }) }
          }
        }

        Column {
          width: parent.width
          spacing: Style.spacing.xs

          Row {
            width: parent.width
            spacing: 0

            Text {
              id: rightLbl
              textFormat: Text.PlainText
              text: strings.t("clock.margin.right")
              color: Commons.Color.menu.text
              font.family: Style.font.family
              font.pixelSize: Style.font.subtitle
              font.bold: true
            }

            Item {
              width: Math.max(0, parent.width - rightLbl.implicitWidth - rightValue.implicitWidth)
              height: Math.max(rightLbl.implicitHeight, rightValue.implicitHeight)
            }

            Text {
              id: rightValue
              textFormat: Text.PlainText
              text: strings.t("clock.units.pixels").arg(Commons.I18n.formatNumber(root.settings.marginRight))
              color: Commons.Color.accent
              font.family: Style.font.family
              font.pixelSize: Style.font.subtitle
              font.bold: true
            }
          }

          PanelSlider {
            width: parent.width
            minimum: 0
            maximum: 160
            step: 4
            integer: true
            value: root.settings.marginRight
            onMoved: function(v) { root.patch({ marginRight: v }) }
          }
        }

        Column {
          width: parent.width
          spacing: Style.spacing.xs

          Row {
            width: parent.width
            spacing: 0

            Text {
              id: bottomLbl
              textFormat: Text.PlainText
              text: strings.t("clock.margin.bottom")
              color: Commons.Color.menu.text
              font.family: Style.font.family
              font.pixelSize: Style.font.subtitle
              font.bold: true
            }

            Item {
              width: Math.max(0, parent.width - bottomLbl.implicitWidth - bottomValue.implicitWidth)
              height: Math.max(bottomLbl.implicitHeight, bottomValue.implicitHeight)
            }

            Text {
              id: bottomValue
              textFormat: Text.PlainText
              text: strings.t("clock.units.pixels").arg(Commons.I18n.formatNumber(root.settings.marginBottom))
              color: Commons.Color.accent
              font.family: Style.font.family
              font.pixelSize: Style.font.subtitle
              font.bold: true
            }
          }

          PanelSlider {
            width: parent.width
            minimum: 0
            maximum: 160
            step: 4
            integer: true
            value: root.settings.marginBottom
            onMoved: function(v) { root.patch({ marginBottom: v }) }
          }
        }
      }
    }
  }
}
