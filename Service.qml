import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire
import Qt.labs.folderlistmodel
import qs.Commons as Commons
import "TimerModel.js" as Model
import "Extras.js" as Extras
import "."

// One instance for the whole shell, so every monitor shows the same timer and
// a finished one is announced once.
Item {
  id: root

  property var shell: null

  signal panelRequested()
  signal statsRequested()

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

  // Something that just happened, shown in the pill for a few seconds.
  property var notice: null
  function announce(kind, glyph, text, data, ms) {
    notice = { kind: kind, glyph: glyph, text: text, data: data || "" }
    noticeTimer.interval = ms
    noticeTimer.restart()
  }
  function dismissNotice() { noticeTimer.stop(); notice = null }
  Timer { id: noticeTimer; onTriggered: root.notice = null }

  // Everything already there when the shell starts is old news.
  property bool settled: false
  Timer { interval: 2000; running: true; onTriggered: root.settled = true }
  readonly property double startedAt: Date.now()

  readonly property var sink: Pipewire.defaultAudioSink
  readonly property var streams: (Pipewire.nodes ? Pipewire.nodes.values : []).filter(function(n) { return n && n.isStream })
  PwObjectTracker { objects: root.streams.concat(root.sink ? [root.sink] : []) }

  function capturing(mediaClass) {
    return streams.some(function(n) {
      var p = n.properties || {}
      return p["media.class"] === mediaClass && p["stream.capture.sink"] !== "true" && p["stream.monitor"] !== "true"
    })
  }
  readonly property bool micInUse: capturing("Stream/Input/Audio")
  readonly property bool cameraInUse: capturing("Stream/Input/Video")

  function volumeChanged() {
    if (!settled || !sink || !sink.audio) return
    var muted = sink.audio.muted
    announce("volume", muted ? "\u{F075F}" : "\u{F057E}",
      Commons.I18n.formatNumber(Math.round(sink.audio.volume * 100)) + "%", "", 1500)
  }
  Connections {
    target: root.sink ? root.sink.audio : null
    function onVolumeChanged() { root.volumeChanged() }
    function onMutedChanged() { root.volumeChanged() }
  }

  // Notifications, read from the file the shell keeps of those on screen.
  property var seen: ({})
  Commons.WatchedFile {
    id: live
    path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/omarchy/notifications/live.json"
    onTextChanged: root.readNotifications()
  }
  function readNotifications() {
    var next = ({})
    Extras.rows(live.text).forEach(function(r) {
      var key = String(r.key || r.originalId) + ":" + r.ts
      next[key] = true
      if (seen[key] || !(r.ts * 1000 >= startedAt)) return
      // Our own timer alert is already what the pill shows.
      if (r.summary === strings.t("done")) return
      // Omarchy blanks login codes before writing this file; its own toast offers to copy them.
      var body = r.body === "[redacted]" ? "" : r.body
      announce("message", "\u{F009A}", Extras.oneLine(r.summary + (body ? "  ·  " + body : ""), 80), "", 5000)
    })
    seen = next
  }
  // The newest picture saved since the shell started.
  property url shot: ""
  readonly property string pictures: Quickshell.env("OMARCHY_SCREENSHOT_DIR") || Quickshell.env("XDG_PICTURES_DIR") || Quickshell.env("HOME") + "/Pictures"
  FolderListModel {
    id: folder
    folder: "file://" + root.pictures
    nameFilters: ["*.png", "*.jpg", "*.jpeg"]
    showDirs: false
    sortField: FolderListModel.Time
    onCountChanged: shotTimer.restart()
  }
  // A moment's wait, so the file is completely written.
  Timer {
    id: shotTimer
    interval: 500
    onTriggered: {
      if (folder.count === 0) return
      var url = folder.get(0, "fileUrl")
      if (!(folder.get(0, "fileModified").getTime() >= root.startedAt) || url === root.shot) return
      root.shot = url
      root.announce("shot", "\u{F02E9}", strings.t("newPicture"), "", 8000)
    }
  }
  function openShot() { if (String(shot)) Quickshell.execDetached(["xdg-open", String(shot)]) }

  property var todos: []
  FileView { id: todoFile; path: root.stateDir + "/todos.json"; blockLoading: true; printErrors: false }
  function saveTodos(next) { todos = next; todoFile.setText(JSON.stringify(next)) }
  function addTodo(text) {
    var t = Extras.oneLine(text, 120)
    if (t) saveTodos(todos.concat([t]))
  }
  function removeTodo(index) { saveTodos(todos.filter(function(_, i) { return i !== index })) }

  property var event: null
  readonly property string calendars: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/omarchy-pill/calendars"
  Process {
    id: calendarProc
    command: ["python3", "-I", Qt.resolvedUrl("next_event.py").toString().replace("file://", ""), root.calendars]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          var v = JSON.parse(text)
          root.event = v && v.start ? v : null
        } catch (e) {
          root.event = null
        }
      }
    }
  }
  // The clock the next event is measured against.
  property double minute: Date.now()
  Timer {
    interval: 60000
    repeat: true
    running: true
    property int ticks: 0
    onTriggered: {
      root.minute = Date.now()
      ticks++
      if (ticks % 5 === 0 || (root.event && root.event.start * 1000 < root.minute)) calendarProc.running = true
    }
  }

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

  Component.onDestruction: if (Shared.service === root) Shared.service = null

  Component.onCompleted: {
    Shared.service = root
    Quickshell.execDetached(["mkdir", "-p", stateDir])
    timer = Model.parse(file.text())
    todos = Extras.todos(todoFile.text())
    calendarProc.running = true
    sampling.load()
    update()
  }

  Switcher { id: switcher }
  readonly property alias sampler: sampling
  Sampler { id: sampling; stateDir: root.stateDir }
  GlobalShortcut { appid: "omarchy-pill"; name: "next"; onPressed: switcher.step(1) }
  GlobalShortcut { appid: "omarchy-pill"; name: "previous"; onPressed: switcher.step(-1) }
  // A release binding may report either edge; committing twice does nothing.
  GlobalShortcut { appid: "omarchy-pill"; name: "commit"; onPressed: switcher.commit(); onReleased: switcher.commit() }

  IpcHandler {
    target: "lrdb.pill"
    function start(minutes: string): void { root.start(minutes) }
    function toggle(): void { root.toggle() }
    function cancel(): void { root.cancel() }
    function switcherNext(): void { switcher.step(1) }
    function switcherCancel(): void { switcher.cancel() }
    function panel(): void { root.panelRequested() }
    function stats(): void { root.statsRequested() }
    function todo(text: string): void { root.addTodo(text) }
    function calendar(): void { calendarProc.running = true }
  }
}
