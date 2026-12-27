import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons

// Alt+Tab with live window pictures, most recently used first.
Item {
  id: root

  property bool active: false
  property bool ready: false
  property var windows: []
  property int index: 0
  property int pending: 0
  property bool commitPending: false

  function step(by) {
    if (active) {
      if (ready && windows.length) index = (index + by + windows.length) % windows.length
      else pending += by
      return
    }
    active = true
    ready = false
    commitPending = false
    pending = by
    Hyprland.refreshToplevels()
    collect.restart()
  }

  function cancel() {
    active = false
    ready = false
    windows = []
    collect.stop()
  }

  function commit() {
    if (!active) return
    if (!ready) { commitPending = true; return }
    var chosen = windows[index]
    cancel()
    if (!chosen) return
    target = String(chosen.address).replace(/^0x/, "")
    focusLater.restart()
  }

  // Focus only once the switcher is gone: while it holds the keyboard, closing it
  // hands focus back to the window it came from.
  property string target: ""
  Timer {
    id: focusLater
    interval: 60
    onTriggered: {
      if (!/^[0-9a-f]+$/.test(root.target)) return
      Quickshell.execDetached(["hyprctl", "--batch",
        "dispatch hl.dsp.focus({ window = \"address:0x" + root.target + "\" }) ; dispatch hl.dsp.window.bring_to_top()"])
    }
  }

  function age(t) {
    var id = t.lastIpcObject ? t.lastIpcObject.focusHistoryID : undefined
    return id === undefined ? 1000 : id
  }

  // Hyprland answers the refresh a moment later.
  Timer {
    id: collect
    interval: 40
    onTriggered: {
      var list = Hyprland.toplevels.values.filter(function(t) { return t && t.wayland })
      list.sort(function(a, b) { return root.age(a) - root.age(b) })
      root.windows = list
      root.index = list.length ? ((root.pending % list.length) + list.length) % list.length : 0
      root.ready = true
      if (!list.length) root.cancel()
      else if (root.commitPending) root.commit()
    }
  }

  // Never hold the keyboard for long, whatever goes wrong with the Alt release.
  Timer { interval: 20000; running: root.active; onTriggered: root.cancel() }

  LazyLoader {
    active: root.ready

    PanelWindow {
      id: window
      screen: {
        var focused = Hyprland.focusedMonitor
        var match = Quickshell.screens.filter(function(s) { return focused && s.name === focused.name })
        return match.length ? match[0] : Quickshell.screens[0]
      }
      anchors { top: true; bottom: true; left: true; right: true }
      color: "transparent"
      exclusionMode: ExclusionMode.Ignore
      WlrLayershell.namespace: "omarchy-pillbox-switcher"
      WlrLayershell.layer: WlrLayer.Overlay
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

      MouseArea { anchors.fill: parent; onClicked: root.cancel() }

      Rectangle {
        id: card
        anchors.centerIn: parent
        readonly property int tileWidth: Style.space(240)
        readonly property int tileHeight: Style.space(180)
        readonly property int columns: Math.max(1, Math.min(root.windows.length, Math.floor((window.width - Style.space(80)) / tileWidth)))
        width: grid.width + Style.space(24)
        height: Math.min(grid.height + Style.space(24), window.height - Style.space(80))
        radius: Style.space(18)
        color: Util.alpha(Commons.Color.popups.background, 0.82)
        border.color: Util.alpha(Commons.Color.popups.text, 0.18)

        focus: true
        Keys.onPressed: function(event) {
          if (event.key === Qt.Key_Escape) root.cancel()
          else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) root.commit()
          else if (event.key === Qt.Key_Right || event.key === Qt.Key_Tab) root.step(1)
          else if (event.key === Qt.Key_Left || event.key === Qt.Key_Backtab) root.step(-1)
          else return
          event.accepted = true
        }
        Keys.onReleased: function(event) {
          if (event.key === Qt.Key_Alt) { root.commit(); event.accepted = true }
        }

        GridView {
          id: grid
          anchors.centerIn: parent
          width: card.columns * card.tileWidth
          cellWidth: card.tileWidth
          cellHeight: card.tileHeight
          height: Math.min(Math.ceil(root.windows.length / card.columns) * cellHeight, window.height - Style.space(104))
          clip: true
          model: root.windows
          currentIndex: root.index

          delegate: Rectangle {
            id: tile
            required property var modelData
            required property int index
            width: grid.cellWidth
            height: grid.cellHeight
            radius: Style.space(12)
            color: index === root.index ? Util.alpha(Commons.Color.accent, 0.25) : "transparent"
            border.color: index === root.index ? Commons.Color.accent : "transparent"
            border.width: 2

            ScreencopyView {
              id: view
              anchors.horizontalCenter: parent.horizontalCenter
              anchors.verticalCenter: parent.verticalCenter
              anchors.verticalCenterOffset: -Style.space(12)
              captureSource: tile.modelData.wayland
              live: true
              constraintSize: Qt.size(tile.width - Style.space(20), tile.height - Style.space(48))
            }
            Text {
              textFormat: Text.PlainText
              anchors.bottom: parent.bottom
              anchors.bottomMargin: Style.space(8)
              anchors.horizontalCenter: parent.horizontalCenter
              width: parent.width - Style.space(20)
              horizontalAlignment: Text.AlignHCenter
              elide: Text.ElideRight
              text: tile.modelData.title
              color: Commons.Color.popups.text
              font.family: Style.font.family
              font.pixelSize: Style.font.bodySmall
            }
            MouseArea {
              anchors.fill: parent
              onClicked: { root.index = tile.index; root.commit() }
            }
          }
        }
      }
    }
  }
}
