import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// An icon per window. Hover for a live preview that can send it to a workspace.
// After them, apps you used lately that are not open now: click to start one again.
Item {
  id: root

  required property QtObject bar
  property bool vertical: false
  property int barSize: 0

  property var shown: null
  property Item anchor: root
  property bool popupOpen: false
  function close() { popupOpen = false; shown = null }

  Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  readonly property var windows: ToplevelManager.toplevels.values

  function iconFor(appId) {
    var entry = DesktopEntries.heuristicLookup(appId)
    return Quickshell.iconPath(entry && entry.icon ? entry.icon : appId, "application-x-executable")
  }

  function sendTo(toplevel, workspace) {
    var match = Hyprland.toplevels.values.filter(function(t) { return t.wayland === toplevel })[0]
    var address = match ? String(match.address).replace(/^0x/, "") : ""
    if (!/^[0-9a-f]+$/.test(address)) return
    Quickshell.execDetached(["hyprctl", "dispatch",
      "hl.dsp.window.move({ workspace = " + Number(workspace) + ", window = \"address:0x" + address + "\", follow = false })"])
    close()
  }

  // Recently used apps, newest first. Windows that are open are kept at the front.
  readonly property string stateFile: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state")
    + "/omarchy-pill/recent-apps.json"
  property var recent: []
  readonly property var openIds: windows.map(function(w) { return w.appId })
  readonly property var recentClosed: recent.filter(function(id) { return openIds.indexOf(id) === -1 }).slice(0, 5)

  FileView {
    id: recentFile
    path: root.stateFile
    blockLoading: true
    printErrors: false
    onLoaded: {
      try {
        var list = JSON.parse(text())
        if (Array.isArray(list)) root.recent = list.filter(function(id) { return typeof id === "string" && id }).slice(0, 20)
      } catch (e) {}
    }
  }

  function remember() {
    var next = openIds.filter(function(id, i) { return id && openIds.indexOf(id) === i })
    if (!next.length) return
    next = next.concat(recent.filter(function(id) { return next.indexOf(id) === -1 })).slice(0, 20)
    if (JSON.stringify(next) === JSON.stringify(recent)) return
    recent = next
    Quickshell.execDetached(["mkdir", "-p", root.stateFile.replace(/\/[^\/]*$/, "")])
    recentFile.setText(JSON.stringify(next))
  }
  onOpenIdsChanged: remember()

  function launch(appId) {
    var entry = DesktopEntries.heuristicLookup(appId)
    if (entry) { entry.execute(); return }
    // Omarchy's own windows (org.omarchy.agent, org.omarchy.terminal, ...) have no desktop entry.
    if (appId.indexOf("org.omarchy.") === 0) {
      var name = appId.slice("org.omarchy.".length)
      var cmd = name === "terminal" ? ["omarchy-launch-terminal"]
        : name === "agent" ? ["omarchy-agent"]
        : name === "browser" ? ["omarchy-launch-browser"]
        : ["omarchy-launch-tui", "--app-id=" + appId, "omarchy-" + name]
      Quickshell.execDetached(cmd)
    }
  }

  readonly property int recentSpan: recents.visible ? (vertical ? recents.height : recents.width) + Style.space(6) : 0
  implicitWidth: vertical ? barSize : row.width + recentSpan
  implicitHeight: vertical ? row.height + recentSpan : barSize

  // Time to move the pointer from the icon to the preview.
  Timer {
    interval: 350
    running: root.popupOpen && !popup.containsMouse && !hover.hovered
    onTriggered: root.close()
  }
  HoverHandler { id: hover }

  Grid {
    id: row
    x: root.vertical ? (root.width - width) / 2 : 0
    y: root.vertical ? 0 : (root.height - height) / 2
    columns: root.vertical ? 1 : Math.max(1, root.windows.length)

    Repeater {
      model: root.windows
      Item {
        id: icon
        required property var modelData
        width: Style.space(26)
        height: Style.space(26)

        Image {
          anchors.centerIn: parent
          width: Style.space(18)
          height: width
          sourceSize: Qt.size(width * 2, height * 2)
          source: root.iconFor(icon.modelData.appId)
          scale: area.containsMouse ? 1.3 : 1
          opacity: icon.modelData.activated || area.containsMouse ? 1 : 0.7
          Behavior on scale { NumberAnimation { duration: Style.duration(180); easing.type: Easing.OutBack } }
        }
        MouseArea {
          id: area
          anchors.fill: parent
          hoverEnabled: true
          acceptedButtons: Qt.LeftButton | Qt.MiddleButton
          cursorShape: Qt.PointingHandCursor
          onEntered: { root.shown = icon.modelData; root.anchor = icon; root.popupOpen = true }
          onClicked: function(mouse) {
            if (mouse.button === Qt.MiddleButton) icon.modelData.close()
            else { root.close(); icon.modelData.activate() }
          }
        }
      }
    }
  }

  // One small button for recents; the apps themselves live in a card.
  property bool recentsOpen: false
  QtObject { id: recentsOwner; function close() { root.recentsOpen = false } }

  Item {
    id: recents
    visible: root.recentClosed.length > 0
    width: Style.space(26)
    height: Style.space(26)
    x: root.vertical ? (root.width - width) / 2 : row.width + Style.space(6)
    y: root.vertical ? row.height + Style.space(6) : (root.height - height) / 2

    Text {
      textFormat: Text.PlainText
      anchors.centerIn: parent
      text: "\udb80\udeda"
      color: root.bar ? root.bar.barForeground : "white"
      opacity: root.recentsOpen || recentsArea.containsMouse ? 1 : 0.6
      font.family: root.bar ? root.bar.fontFamily : Style.font.family
      font.pixelSize: Style.font.body
    }
    MouseArea {
      id: recentsArea
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: { root.close(); root.recentsOpen = !root.recentsOpen }
    }
  }

  PopupCard {
    id: recentsCard
    anchorItem: recents
    bar: root.bar
    owner: recentsOwner
    open: root.recentsOpen && root.recentClosed.length > 0
    contentWidth: recentsCard.fittedContentWidth(Style.space(240))
    contentHeight: recentsCard.fittedContentHeight(recentsColumn.implicitHeight)

    Column {
      id: recentsColumn
      width: parent.width
      spacing: Style.space(2)

      Text {
        textFormat: Text.PlainText
        text: strings.t("recent")
        color: Commons.Color.popups.text
        opacity: 0.6
        font.family: Style.font.family
        font.pixelSize: Style.font.bodySmall
      }
      Repeater {
        model: root.recentClosed
        Item {
          id: item
          required property string modelData
          width: recentsColumn.width
          height: Style.space(30)
          readonly property var entry: DesktopEntries.heuristicLookup(modelData)

          Rectangle {
            anchors.fill: parent
            radius: Style.space(6)
            color: Commons.Color.popups.text
            opacity: recentArea.containsMouse ? 0.12 : 0
          }
          Image {
            id: recentIcon
            x: Style.space(6)
            anchors.verticalCenter: parent.verticalCenter
            width: Style.space(18)
            height: width
            sourceSize: Qt.size(width * 2, height * 2)
            source: root.iconFor(item.modelData)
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
            onClicked: { root.recentsOpen = false; root.launch(item.modelData) }
          }
        }
      }
    }
  }

  PopupCard {
    id: popup
    anchorItem: root.anchor
    bar: root.bar
    owner: root
    triggerMode: "hover"
    open: root.popupOpen && !!root.shown
    contentWidth: popup.fittedContentWidth(Style.space(300))
    contentHeight: popup.fittedContentHeight(column.implicitHeight)

    Column {
      id: column
      width: parent.width
      spacing: Style.space(6)

      Text {
        textFormat: Text.PlainText
        width: parent.width
        elide: Text.ElideRight
        text: root.shown ? root.shown.title : ""
        color: Commons.Color.popups.text
        font.family: Style.font.family
        font.pixelSize: Style.font.bodySmall
      }
      ScreencopyView {
        anchors.horizontalCenter: parent.horizontalCenter
        captureSource: popup.visible ? root.shown : null
        live: true
        constraintSize: Qt.size(column.width, Style.space(180))
        MouseArea { anchors.fill: parent; onClicked: { var w = root.shown; root.close(); w.activate() } }
      }
      Row {
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: Style.space(4)
        Text {
          textFormat: Text.PlainText
          anchors.verticalCenter: parent.verticalCenter
          text: strings.t("moveTo")
          color: Commons.Color.popups.text
          font.family: Style.font.family
          font.pixelSize: Style.font.bodySmall
        }
        Repeater {
          model: 5
          Button {
            required property int index
            text: String(index + 1)
            foreground: Commons.Color.popups.text
            onClicked: root.sendTo(root.shown, index + 1)
          }
        }
      }
    }
  }
}
