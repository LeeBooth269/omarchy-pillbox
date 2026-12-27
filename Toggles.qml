import QtQuick
import Quickshell
import Quickshell.Io
import "NotifModel.js" as Model

// Do Not Disturb, Night Light, Stay Awake and screen recording: what they are now, and a way to flip each,
// through Omarchy's own commands.
Item {
  id: root

  property bool dnd: false
  property bool night: false
  property bool awake: false
  property bool recording: false

  function refresh() { probe.running = true }

  Process {
    id: probe
    command: ["sh", "-c",
      "echo dnd=$(omarchy-shell notifications isDnd 2>/dev/null);" +
      "echo night=$(omarchy-toggle-nightlight --status 2>/dev/null | jq -r .enabled 2>/dev/null);" +
      "[ -f \"$HOME/.local/state/omarchy/indicators/stay-awake\" ] && echo awake=true || echo awake=false;" +
      "omarchy-capture-screenrecording --status >/dev/null 2>&1 && echo recording=true || echo recording=false"]
    stdout: StdioCollector {
      onStreamFinished: {
        var t = Model.toggles(text)
        root.dnd = t.dnd
        root.night = t.night
        root.awake = t.awake
        root.recording = t.recording
      }
    }
  }

  // Run a command, then look again.
  Process { id: act; onExited: root.refresh() }
  function run(command) { act.command = command; act.running = true }

  function toggleDnd() { run(["omarchy-toggle-notification-silencing"]) }
  function toggleNight() { run(["omarchy-toggle-nightlight"]) }
  function toggleAwake() { run(["omarchy-toggle-idle", "toggle"]) }
  // Recording opens its own picker when it starts; stopping needs no questions.
  function toggleRecording() {
    if (recording) run(["omarchy-capture-screenrecording", "--stop-recording"])
    else Quickshell.execDetached(["omarchy-capture-screenrecording"])
  }
}
