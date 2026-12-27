import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// Every open window with a live preview: click to go to it, middle click or the cross to close it,
// the numbers send it to a workspace. Below, apps you used lately that are not open now.
Column {
  id: root

  property var apps: null
  property bool active: false
  signal closeRequested()

  // Up and Down highlight a window, then a recent app; Enter opens it.
  property int selected: -1
  readonly property int count: windows.length + (apps ? apps.recentClosed.length : 0)
  function choose() {
    if (selected < 0) return
    if (selected < windows.length) { closeRequested(); windows[selected].activate() }
    else if (apps) { var id = apps.recentClosed[selected - windows.length]; if (id) { closeRequested(); apps.launch(id) } }
  }

  spacing: Style.space(6)

  Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  readonly property var windows: apps ? apps.windows : []

  Text {
    textFormat: Text.PlainText
    visible: root.windows.length === 0
    text: strings.t("noWindows")
    color: Commons.Color.popups.text
    opacity: 0.7
    font.family: Style.font.family
    font.pixelSize: Style.font.body
  }

  Repeater {
    model: root.windows

    Item {
      id: card
      required property var modelData
      required property int index
      readonly property bool picked: root.selected === index
      width: root.width
      height: Style.space(76)

      HoverHandler { id: hover }

      Rectangle {
        anchors.fill: parent
        radius: Style.space(8)
        color: Commons.Color.popups.text
        opacity: card.picked ? 0.32 : hover.hovered ? 0.14 : 0.07
        border.width: card.picked ? 2 : 0
        border.color: Commons.Color.accent
      }

      MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        onClicked: function(mouse) {
          if (mouse.button === Qt.MiddleButton) card.modelData.close()
          else { root.closeRequested(); card.modelData.activate() }
        }
      }

      Item {
        id: thumb
        x: Style.space(6)
        width: Style.space(110)
        height: parent.height - Style.space(12)
        anchors.verticalCenter: parent.verticalCenter
        clip: true
        ScreencopyView {
          anchors.centerIn: parent
          captureSource: root.active ? card.modelData : null
          live: true
          constraintSize: Qt.size(thumb.width, thumb.height)
        }
      }

      Column {
        x: thumb.x + thumb.width + Style.space(8)
        width: parent.width - x - Style.space(6)
        anchors.verticalCenter: parent.verticalCenter
        spacing: Style.space(6)

        Row {
          width: parent.width
          spacing: Style.space(6)
          Image {
            id: appIcon
            width: Style.space(18)
            height: width
            sourceSize: Qt.size(width * 2, height * 2)
            source: root.apps ? root.apps.iconFor(card.modelData.appId) : ""
          }
          Text {
            textFormat: Text.PlainText
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - appIcon.width - closeButton.width - parent.spacing * 2
            elide: Text.ElideRight
            text: card.modelData.title
            color: Commons.Color.popups.text
            font.family: Style.font.family
            font.pixelSize: Style.font.bodySmall
          }
          Button {
            id: closeButton
            iconText: "󰅖"
            foreground: Commons.Color.popups.text
            onClicked: card.modelData.close()
          }
        }

        Row {
          width: parent.width
          spacing: Style.space(2)
          // Where the window is now is lit; the others are where a click moves it.
          readonly property int here: root.apps ? root.apps.workspaceOf(card.modelData) : 0
          Text {
            textFormat: Text.PlainText
            anchors.verticalCenter: parent.verticalCenter
            rightPadding: Style.space(2)
            text: strings.t("moveTo")
            color: Commons.Color.popups.text
            opacity: hover.hovered || card.picked ? 0.9 : 0.55
            font.family: Style.font.family
            font.pixelSize: Style.font.bodySmall
          }
          Repeater {
            model: 5
            Button {
              required property int index
              text: String(index + 1)
              foreground: Commons.Color.popups.text
              selected: parent.here === index + 1
              bordered: selected
              opacity: selected || hover.hovered || card.picked ? 1 : 0.6
              tooltipText: selected ? strings.t("workspaceHere") : strings.t("workspaceMove").replace("%1", String(index + 1))
              onClicked: root.apps.sendTo(card.modelData, index + 1)
            }
          }
        }
      }
    }
  }

  Text {
    textFormat: Text.PlainText
    text: strings.t("recent")
    color: Commons.Color.popups.text
    opacity: 0.6
    font.family: Style.font.family
    font.pixelSize: Style.font.bodySmall
  }
  Text {
    textFormat: Text.PlainText
    visible: !root.apps || root.apps.recentClosed.length === 0
    text: strings.t("noRecent")
    color: Commons.Color.popups.text
    opacity: 0.5
    font.family: Style.font.family
    font.pixelSize: Style.font.bodySmall
  }
  Repeater {
    model: root.apps ? root.apps.recentClosed : []
    Item {
      id: item
      required property string modelData
      required property int index
      readonly property bool picked: root.selected === root.windows.length + index
      width: root.width
      height: Style.space(30)
      readonly property var entry: DesktopEntries.heuristicLookup(modelData)

      Rectangle {
        anchors.fill: parent
        radius: Style.space(6)
        color: Commons.Color.popups.text
        opacity: item.picked ? 0.32 : recentArea.containsMouse ? 0.12 : 0
        border.width: item.picked ? 2 : 0
        border.color: Commons.Color.accent
      }
      Image {
        id: recentIcon
        x: Style.space(6)
        anchors.verticalCenter: parent.verticalCenter
        width: Style.space(18)
        height: width
        sourceSize: Qt.size(width * 2, height * 2)
        source: root.apps ? root.apps.iconFor(item.modelData) : ""
      }
      Text {
        textFormat: Text.PlainText
        anchors.left: recentIcon.right
        anchors.leftMargin: Style.space(8)
        anchors.right: parent.right
        anchors.rightMargin: Style.space(6)
        anchors.verticalCenter: parent.verticalCenter
        elide: Text.ElideRight
        text: item.entry && item.entry.name ? item.entry.name : item.modelData
        color: Commons.Color.popups.text
        font.family: Style.font.family
        font.pixelSize: Style.font.bodySmall
      }
      MouseArea {
        id: recentArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.apps.launch(item.modelData)
      }
    }
  }
}
