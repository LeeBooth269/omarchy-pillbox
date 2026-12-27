# Pillbox

An Omarchy bar plugin: one pill showing what's playing, a timer, the next event and what just happened, which opens into a panel.
Inspired by the pill in [Smooth](https://github.com/fursonek/smooth), a shell for Windows; no code from it is used.

## Install

```bash
gh auth login && gh auth setup-git    # once, as this repository is private
omarchy plugin add <this repo's git URL> --enable
python3 ~/.config/omarchy/plugins/leebooth269.pillbox/install.py
```

The last step adds the key bindings and the pill, and builds the islands bar. It backs up what it edits.

Update later with `omarchy plugin update leebooth269.pillbox`, then run `install.py` again.

## Tabs

Click the pill and its panel opens with seven tabs: **Home** (switches for Silence, Night Light, Stay Awake and screen
recording, then player, timer, events, to-dos, parked files, the newest picture), **Apps** (every open window with a live preview: click to go there, middle click or the cross to close it, the
numbers send it to a workspace; below, apps you used lately), **Inbox** (what Omarchy's notifications showed lately, read from its own history file, with a
button to silence them), **Calendar** (a month, Monday first, with a dot on days that have events: yours and those of the calendars below; click a day
for its list, PageUp and PageDown change month), **Stats** (below), **Wallpaper** (the theme's
backgrounds, next, and tinting the islands with the wallpaper's colour) and **Settings** (°C or °F, whether the idle pill
shows the temperature or the Claude Code dot, whether Pomodoro starts each focus by itself, and which tabs show). Left and Right switch tab, Up and Down highlight an item and Enter opens it. Home also has a volume slider. While idle the pill
shows the temperature. `Super+Alt+P` opens Home ready to type. From a terminal: `omarchy-shell leebooth269.pillbox apps`
(or `inbox`, `stats`, `wallpaper`, `panel`).

Earlier versions put apps, stats and the wallpaper button on the bar as separate widgets. `install.py` takes those off.

## Use

| On the pill | Does |
|---|---|
| Left click | Open the panel: player, seek bar, timer |
| Right click | Pause or resume the timer, else play or pause; dismisses a finished timer |
| Middle click | Next track |

Pomodoro rounds start the next phase by themselves, silence notifications during focus, and tell you when each ends.
The panel's Skip moves to the next phase and Cancel ends the session.

From a terminal or keybinding:

```bash
omarchy-shell leebooth269.pillbox start 10   # minutes
omarchy-shell leebooth269.pillbox toggle
omarchy-shell leebooth269.pillbox cancel
```

## What the pill shows

Volume changes, notifications, a new picture in `~/Pictures`, a timer, music, or the next event in the hour before it.
A red icon marks a microphone or camera in use. The panel holds the player, timer, next event, to-do list and newest
picture (click to open, or drag it out).

Login codes are left to Omarchy's own notification pop-up: it blanks them before saving, so the pill never sees them.

## Alt+Tab

Live previews of your windows. Add this line to `~/.config/hypr/bindings.lua`; it replaces Omarchy's plain window cycling,
and does nothing if the plugin is removed:

```lua
pcall(dofile, os.getenv("HOME") .. "/.config/omarchy/plugins/leebooth269.pillbox/hypr/bindings.lua")
```

Hold Alt and press Tab to move, release Alt to switch, Escape to stay.

## Glass islands bar

```bash
python3 ~/.config/omarchy/plugins/leebooth269.pillbox/bar/islands.py
```

This clones the device's own Omarchy bar and patches the copy into three floating islands. For the blur, add to
`~/.config/hypr/bindings.lua`:

```lua
pcall(dofile, os.getenv("HOME") .. "/.config/omarchy/plugins/leebooth269.pillbox/hypr/islands.lua")
```

`omarchy bar reset` goes back to the stock bar. A cloned bar does not receive Omarchy's updates: after an update,
run `bar/islands.py --undo` and then `bar/islands.py` again.

## Typing into the panel

| Type | Does |
|---|---|
| `Dentist at 3pm tomorrow`, `Lunch friday 12:30`, `Call mum in 2 hours` | adds an event |
| `timer 10` | starts a timer |
| `focus 25` | starts a timer with notifications silenced until it ends |
| `pomo`, `pomo 50/10/20` | starts Pomodoro rounds: focus, break, focus, break … and a long break after every fourth focus (minutes are focus/break/long break, default 25/5/15) |
| `yt lo-fi`, `gh rust`, `g weather` | searches YouTube, GitHub or Google |
| `w amazon.co.uk` | opens a web address |
| anything else, or `todo …` | adds a to-do |

The same works from a terminal: `omarchy-shell leebooth269.pillbox run "focus 25"`. Drop files on the pill to park them,
then drag them from the panel into another program.

## Stats

The Stats tab shows memory, processor, disk, the weather, AI usage limits, today's GitHub contributions and screen time.
The weather comes from wttr.in for the place set with `omarchy-weather-location`. AI usage reads the files Omarchy's
agents panel keeps in `~/.local/state/omarchy/agents/usage/`, so the pill asks no AI service for anything: it lists each
agent's limits and tokens today. The pill also warns for ten seconds when a limit passes 90%, and again at 100%, once per window. GitHub is asked every 15 minutes through your `gh` sign-in. Screen time counts the
focused app until you have been idle for 5 minutes, keeps 7 days, and stays on this machine.

## Claude Code

`install.py` adds hooks to `~/.claude/settings.json` (backed up first, next to any you have). While Claude Code works the pill
shows a small blue dot; when it stops to ask for permission the dot turns red and the pill says so. The hooks only write an
empty file per session into `~/.local/state/omarchy-pillbox/agents/` (`agent/hook.sh`). Switch the dot off in Settings.

## Calendar

Put one `.ics` address or file path per line in `~/.config/omarchy-pillbox/calendars`, then run
`omarchy-shell leebooth269.pillbox calendar`. The file stays outside this repository, because such addresses are secret.
Repeating events are supported in their simple forms; moved single occurrences and rules like "second Tuesday" are not.

`omarchy-shell leebooth269.pillbox panel` opens the panel, and `omarchy-shell leebooth269.pillbox todo "Buy milk"` adds a to-do.

## Develop

```bash
node tests/timer.test.js
node tests/extras.test.js
node tests/stats.test.js
node tests/command.test.js
node tests/notif.test.js
node tests/settings.test.js
python3 tests/test_calendar.py
python3 tests/test_islands.py
python3 tests/test_install.py
omarchy plugin validate .
```

After changing `Service.qml`, run `omarchy restart shell`.
