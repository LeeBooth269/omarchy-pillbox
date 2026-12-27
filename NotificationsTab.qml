import QtQuick
import Quickshell
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "NotifModel.js" as Model

// What Omarchy has shown lately, newest first, read from its own history file.
Column {
  id: root

  property var service: null
  property var apps: null
  property bool active: false
  property double nowMs: Date.now()
  onActiveChanged: if (active) nowMs = Date.now()

  spacing: Style.space(6)

  Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  Commons.WatchedFile { id: file; path: Quickshell.env("HOME") + "/.local/state/omarchy/notifications/history.json" }
  readonly property var items: Model.history(file.text, nowMs, 10)

  Button {
    text: strings.t(root.service && root.service.toggles.dnd ? "silenceOff" : "silenceOn")
    foreground: Commons.Color.popups.text
    onClicked: root.service.toggles.toggleDnd()
  }

  Text {
    textFormat: Text.PlainText
    visible: root.items.length === 0
    text: strings.t("noNotifications")
    color: Commons.Color.popups.text
    opacity: 0.6
    font.family: Style.font.family
    font.pixelSize: Style.font.body
  }

  Repeater {
    model: root.items
    Item {
      id: card
      required property var modelData
      width: root.width
      height: texts.height + Style.space(12)

      Rectangle {
        anchors.fill: parent
        radius: Style.space(8)
        color: Commons.Color.popups.text
        opacity: 0.07
      }
      Image {
        id: icon
        x: Style.space(8)
        y: Style.space(8)
        width: Style.space(20)
        height: width
        sourceSize: Qt.size(width * 2, height * 2)
        source: root.apps && card.modelData.icon ? root.apps.iconFor(card.modelData.icon) : ""
        visible: status === Image.Ready
      }
      Column {
        id: texts
        x: icon.visible ? icon.x + icon.width + Style.space(8) : Style.space(8)
        y: Style.space(6)
        width: parent.width - x - Style.space(8)
        spacing: Style.space(2)

        Text {
          textFormat: Text.PlainText
          width: parent.width
          elide: Text.ElideRight
          text: card.modelData.summary
          color: Commons.Color.popups.text
          font.family: Style.font.family
          font.pixelSize: Style.font.bodySmall
          font.bold: true
        }
        Text {
          textFormat: Text.PlainText
          width: parent.width
          visible: text !== ""
          maximumLineCount: 2
          wrapMode: Text.Wrap
          elide: Text.ElideRight
          text: card.modelData.body
          color: Commons.Color.popups.text
          opacity: 0.85
          font.family: Style.font.family
          font.pixelSize: Style.font.bodySmall
        }
        Text {
          textFormat: Text.PlainText
          text: Model.ago(card.modelData.ts, root.nowMs)
          color: Commons.Color.popups.text
          opacity: 0.5
          font.family: Style.font.family
          font.pixelSize: Style.font.bodySmall
        }
      }
    }
  }
}
