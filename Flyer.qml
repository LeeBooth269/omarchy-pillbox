import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.Commons
import "."

// A new picture shrinks from the middle of the screen into the pill.
Item {
  id: root

  property url picture: ""
  function fly(url) {
    if (Style.reduceMotion) return
    picture = url
    loader.active = false
    loader.active = true
  }

  LazyLoader {
    id: loader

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
      // Takes neither clicks nor keys.
      mask: Region {}
      WlrLayershell.namespace: "omarchy-pillbox-flyer"
      WlrLayershell.layer: WlrLayer.Overlay

      Image {
        id: flying
        property real t: 0
        readonly property real startWidth: window.width * 0.4
        width: startWidth + (40 - startWidth) * t
        height: implicitWidth > 0 ? width * implicitHeight / implicitWidth : 0
        x: window.width / 2 + ((Shared.pillX || window.width / 2) - window.width / 2) * t - width / 2
        y: window.height / 2 + (Shared.pillY - window.height / 2) * t - height / 2
        opacity: 1 - t * t * t
        source: root.picture
        sourceSize.width: 800
        asynchronous: true
        onStatusChanged: {
          if (status === Image.Ready) flight.start()
          else if (status === Image.Error) loader.active = false
        }

        SequentialAnimation {
          id: flight
          PauseAnimation { duration: Style.duration(250) }
          NumberAnimation { target: flying; property: "t"; to: 1; duration: Style.duration(420); easing.type: Easing.InOutCubic }
          ScriptAction { script: Qt.callLater(function() { loader.active = false }) }
        }
      }
    }
  }
}
