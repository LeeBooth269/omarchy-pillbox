import QtQuick
import Quickshell
import Quickshell.Io

// The wallpaper's colour, written where the islands bar reads it. Off unless asked for.
Item {
  id: root

  property string stateDir: ""
  property bool on: false
  property string wallpaper: ""

  function set(value) {
    on = value
    flag.setText(value ? "1" : "")
    if (value) probe.running = true
    else { wallpaper = ""; out.setText("") }
  }
  function load() {
    if (flag.text() === "1") { on = true; probe.running = true }
  }

  FileView { id: flag; path: root.stateDir + "/tint.on"; blockLoading: true; printErrors: false }
  FileView { id: out; path: root.stateDir + "/tint"; printErrors: false }

  // The background is a link that moves; follow where it points.
  Process {
    id: probe
    command: ["readlink", "-f", Quickshell.env("HOME") + "/.local/state/omarchy/current/background"]
    stdout: StdioCollector { onStreamFinished: if (root.on) root.wallpaper = text.trim() }
  }
  Timer { interval: 5000; repeat: true; running: root.on; onTriggered: probe.running = true }

  ColorQuantizer {
    source: root.wallpaper ? "file://" + root.wallpaper : ""
    depth: 3
    rescaleSize: 64
    // The most colourful of the few colours found, not the dull average.
    onColorsChanged: {
      if (!root.on || !colors.length) return
      var best = colors[0]
      for (var i = 1; i < colors.length; i++)
        if (colors[i].hsvSaturation * colors[i].hsvValue > best.hsvSaturation * best.hsvValue) best = colors[i]
      out.setText(String(best))
    }
  }
}
