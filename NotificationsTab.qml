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
  onActiveChanged: if (active) { nowMs = Date.now(); expanded = -1 }

  // Up and Down highlight a card; Enter opens it to read in full (and closes it again);
  // Shift+Enter goes to the app that sent it.
  property int selected: -1
  property int expanded: -1
  signal closeRequested()
  readonly property int count: items.length
  function choose() {
    if (selected >= 0 && selected < items.length) expanded = expanded === selected ? -1 : selected
  }
  function windowFor(item) {
    if (!apps || !item) return null
    var all = apps.windows
    var list = []
    for (var i = 0; i < all.length; i++) list.push({ appId: all[i].appId, title: all[i].title })
    var at = Model.windowIndex(item, list)
    return at >= 0 ? all[at] : null
  }
  function openApp() {
    var w = selected >= 0 ? windowFor(items[selected]) : null
    if (w) { closeRequested(); w.activate() }
  }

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
      required property int index
      readonly property bool picked: root.selected === index
      readonly property bool open: root.expanded === index
      width: root.width
      height: texts.height + Style.space(12)

      Rectangle {
        anchors.fill: parent
        radius: Style.space(8)
        color: Commons.Color.popups.text
        opacity: card.picked ? 0.32 : hover.hovered ? 0.14 : 0.07
        border.width: card.picked ? 2 : 0
        border.color: Commons.Color.accent
      }
      HoverHandler { id: hover }
      TapHandler {
        onTapped: { root.selected = card.index; root.expanded = card.open ? -1 : card.index }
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
          wrapMode: card.open ? Text.Wrap : Text.NoWrap
          elide: card.open ? Text.ElideNone : Text.ElideRight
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
          maximumLineCount: card.open ? 1000 : 2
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
          text: Model.ago(card.modelData.ts, root.nowMs) + (card.open && root.windowFor(card.modelData) ? "  ·  " + strings.t("openApp") : "")
          color: Commons.Color.popups.text
          opacity: 0.5
          font.family: Style.font.family
          font.pixelSize: Style.font.bodySmall
        }
      }
    }
  }
}
