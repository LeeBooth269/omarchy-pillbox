import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import qs.Commons as Commons
import "TimerModel.js" as Model

// One instance for the whole shell, so every monitor shows the same timer and
// a finished one is announced once.
Item {
  id: root

  property var shell: null

  property var timer: Model.idle()
  property double now: Date.now()
  readonly property string phase: Model.phase(timer)
  readonly property double timeLeft: Model.left(timer, now)

  readonly property var players: Mpris.players ? Mpris.players.values : []
  readonly property var player: {
    var fallback = null
    for (var i = 0; i < players.length; i++) {
      var p = players[i]
      if (!p || !p.trackTitle) continue
      if (p.isPlaying) return p
      if (!fallback) fallback = p
    }
    return fallback
  }

  readonly property string stateDir: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/omarchy-pill"

  Commons.Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  function save(next) {
    now = Date.now()
    timer = next
    file.setText(JSON.stringify(next))
  }
  function start(minutes) { save(Model.start(minutes, Date.now())) }
  function toggle() { save(Model.toggle(timer, Date.now())) }
  function add(minutes) { save(Model.add(timer, minutes, Date.now())) }
  function cancel() { save(Model.idle()) }

  function update() {
    now = Date.now()
    var next = Model.tick(timer, now)
    if (next === timer) return
    save(next)
    Quickshell.execDetached(["omarchy-notification-send", strings.t("done"),
      strings.t("doneBody").arg(Commons.I18n.formatNumber(Math.round(next.total / 60000)))])
  }

  Timer {
    interval: 250
    repeat: true
    running: root.phase === "running"
    onTriggered: root.update()
  }

  FileView {
    id: file
    path: root.stateDir + "/timer.json"
    blockLoading: true
    printErrors: false
  }

  Component.onCompleted: {
    Quickshell.execDetached(["mkdir", "-p", stateDir])
    timer = Model.parse(file.text())
    update()
  }

  IpcHandler {
    target: "lrdb.pill"
    function start(minutes: string): void { root.start(minutes) }
    function toggle(): void { root.toggle() }
    function cancel(): void { root.cancel() }
  }
}
