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
  property var agents: []
  property var weather: null
  property var screenLog: ({})
  property string today: Stats.day(new Date())
  property var cpuBefore: null

  onWatchedChanged: if (watched) { diskProc.running = true; githubProc.running = true; agentsProc.running = true; weatherProc.running = true }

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

  // AI limits, from the files Omarchy's agents panel keeps up to date: nothing is asked of any service here.
  Timer { interval: 60000; repeat: true; running: root.watched; onTriggered: agentsProc.running = true }
  Process {
    id: agentsProc
    command: ["sh", "-c", "jq -c '{name,ready,limits,limitsStale,todayTotalTokens}' \"${XDG_STATE_HOME:-$HOME/.local/state}\"/omarchy/agents/usage/*.json 2>/dev/null"]
    stdout: StdioCollector { onStreamFinished: root.agents = Stats.agents(text, Date.now()) }
  }

  // Weather for the place Omarchy already uses (omarchy-weather-location), from wttr.in as its own weather does.
  Timer { interval: 900000; repeat: true; running: root.watched; onTriggered: weatherProc.running = true }
  Process {
    id: weatherProc
    command: ["sh", "-c", "p=$(omarchy-weather-location 2>/dev/null); q=$(jq -rn --arg p \"$p\" '$p|@uri'); curl -fsS --max-time 8 \"https://wttr.in/$q?format=j1\""]
    stdout: StdioCollector { onStreamFinished: root.weather = Stats.weather(text) || root.weather }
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
