import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "SettingsModel.js" as Settings

// The few things worth choosing: units, what the idle pill and the panel show.
Column {
  id: root

  property var service: null
  spacing: Style.space(8)

  Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  readonly property var settings: service ? service.settings : Settings.defaults()

  component Choice: Row {
    id: choice
    property string label: ""
    property bool on: false
    signal flipped()
    width: root.width
    spacing: Style.space(6)
    Text {
      textFormat: Text.PlainText
      anchors.verticalCenter: parent.verticalCenter
      width: parent.width - button.width - parent.spacing
      elide: Text.ElideRight
      text: choice.label
      color: Commons.Color.popups.text
      font.family: Style.font.family
      font.pixelSize: Style.font.body
    }
    Button {
      id: button
      text: strings.t(choice.on ? "on" : "off")
      foreground: choice.on ? Commons.Color.accent : Commons.Color.popups.text
      opacity: choice.on ? 1 : 0.6
      onClicked: choice.flipped()
    }
  }

  Row {
    width: root.width
    spacing: Style.space(6)
    Text {
      textFormat: Text.PlainText
      anchors.verticalCenter: parent.verticalCenter
      width: parent.width - unitsRow.width - parent.spacing
      text: strings.t("setUnits")
      color: Commons.Color.popups.text
      font.family: Style.font.family
      font.pixelSize: Style.font.body
    }
    Row {
      id: unitsRow
      spacing: Style.space(2)
      Button {
        text: strings.t("units")
        foreground: root.settings.units === "c" ? Commons.Color.accent : Commons.Color.popups.text
        opacity: root.settings.units === "c" ? 1 : 0.6
        onClicked: root.service.setSetting("units", "c")
      }
      Button {
        text: strings.t("unitsF")
        foreground: root.settings.units === "f" ? Commons.Color.accent : Commons.Color.popups.text
        opacity: root.settings.units === "f" ? 1 : 0.6
        onClicked: root.service.setSetting("units", "f")
      }
    }
  }

  Choice { label: strings.t("setWeatherIdle"); on: root.settings.weatherIdle; onFlipped: root.service.setSetting("weatherIdle", !root.settings.weatherIdle) }
  Choice { label: strings.t("setAgentDot"); on: root.settings.agentDot; onFlipped: root.service.setSetting("agentDot", !root.settings.agentDot) }
  Choice { label: strings.t("setPomoAuto"); on: root.settings.pomoAutoFocus; onFlipped: root.service.setSetting("pomoAutoFocus", !root.settings.pomoAutoFocus) }

  PanelSeparator { foreground: Commons.Color.popups.text }

  Text {
    textFormat: Text.PlainText
    text: strings.t("setTabs")
    color: Commons.Color.popups.text
    opacity: 0.6
    font.family: Style.font.family
    font.pixelSize: Style.font.bodySmall
  }
  Repeater {
    model: Settings.OPTIONAL_TABS
    Choice {
      required property string modelData
      label: strings.t(modelData === "notifications" ? "tabNotifications" : "tab" + modelData.charAt(0).toUpperCase() + modelData.slice(1))
      on: root.settings.hidden.indexOf(modelData) < 0
      onFlipped: root.service.toggleTab(modelData)
    }
  }
}
