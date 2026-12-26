import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "StatsModel.js" as Stats

// Everything the stats islands show, read once for all monitors, and only
// while an island is on a bar.
Item {
  id: root

  property string stateDir: ""
  property int watchers: 0
  readonly property bool watched: watchers > 0

  property var memory: null
  property int cpu: 0
  property var disk: null
  property var github: null
  property var screenLog: ({})
  property string today: Stats.day(new Date())
  property var cpuBefore: null

  onWatchedChanged: if (watched) { diskProc.running = true; githubProc.running = true }

  FileView { id: meminfo; path: "/proc/meminfo"; blockAllReads: true }
  FileView { id: procStat; path: "/proc/stat"; blockAllReads: true }

  Timer {
    interval: 2000
    repeat: true
    running: root.watched
    triggeredOnStart: true
    onTriggered: {
      meminfo.reload()
      procStat.reload()
      root.memory = Stats.memory(meminfo.text())
      var sample = Stats.cpuSample(procStat.text())
      if (root.cpuBefore) root.cpu = Stats.cpuPercent(root.cpuBefore, sample)
      root.cpuBefore = sample
    }
  }

  Timer { interval: 60000; repeat: true; running: root.watched; onTriggered: diskProc.running = true }
  Process {
    id: diskProc
    command: ["df", "-B1", "--output=size,used,avail", "/"]
    stdout: StdioCollector { onStreamFinished: root.disk = Stats.disk(text) }
  }

  // Your own contributions, asked through the gh sign-in; nothing without it.
  Timer { interval: 900000; repeat: true; running: root.watched; onTriggered: githubProc.running = true }
  Process {
    id: githubProc
    command: ["timeout", "20", "gh", "api", "graphql", "-f",
      "query={viewer{contributionsCollection{contributionCalendar{totalContributions weeks{contributionDays{date contributionCount}}}}}}"]
    stdout: StdioCollector { onStreamFinished: root.github = Stats.github(text) || root.github }
  }

  // Screen time: the app in front, counted while you are at the machine.
  IdleMonitor { id: idle; timeout: 300; respectInhibitors: false }
  FileView { id: screenFile; path: root.stateDir + "/screen.json"; blockLoading: true; printErrors: false }

  property double last: Date.now()
  property int unsaved: 0
  Timer {
    interval: 5000
    repeat: true
    running: true
    onTriggered: {
      var now = Date.now()
      var passed = (now - root.last) / 1000
      root.last = now
      root.today = Stats.day(new Date(now))
      var front = ToplevelManager.activeToplevel
      // A long gap means the machine slept.
      if (idle.isIdle || !front || !front.appId || passed > 15) return
      root.screenLog = Stats.addTime(root.screenLog, root.today, front.appId, Math.round(passed))
      if (++root.unsaved >= 6) root.save()
    }
  }
  function save() { unsaved = 0; screenFile.setText(JSON.stringify(screenLog)) }

  function load() { screenLog = Stats.parseLog(screenFile.text()) }
  Component.onDestruction: if (unsaved) save()
}
