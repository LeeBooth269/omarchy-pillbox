import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland

// Open windows and the apps used lately, for the panel's Apps tab. One for the whole shell,
// so what you used is remembered while the panel is closed.
Item {
  id: root

  signal sent()

  readonly property var windows: ToplevelManager.toplevels.values

  function iconFor(appId) {
    var entry = DesktopEntries.heuristicLookup(appId)
    return Quickshell.iconPath(entry && entry.icon ? entry.icon : appId, "application-x-executable")
  }

  // The workspace number a window is on, or 0 when it is not known.
  function workspaceOf(toplevel) {
    var match = Hyprland.toplevels.values.filter(function(t) { return t.wayland === toplevel })[0]
    return match && match.workspace ? Number(match.workspace.id) : 0
  }

  function sendTo(toplevel, workspace) {
    var match = Hyprland.toplevels.values.filter(function(t) { return t.wayland === toplevel })[0]
    var address = match ? String(match.address).replace(/^0x/, "") : ""
    if (!/^[0-9a-f]+$/.test(address)) return
    Quickshell.execDetached(["hyprctl", "dispatch",
      "hl.dsp.window.move({ workspace = " + Number(workspace) + ", window = \"address:0x" + address + "\", follow = false })"])
    sent()
  }

  // Recently used apps, newest first. Windows that are open are kept at the front.
  readonly property string stateFile: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state")
    + "/omarchy-pillbox/recent-apps.json"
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
}
