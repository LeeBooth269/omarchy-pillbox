# Pillbox

One pill on the Omarchy bar for what's playing, a timer, the next event and what just happened. Click it and it opens into
a panel with tabs for your apps, calendar, notifications, system stats, wallpapers and settings.

![Home, Calendar and Stats tabs](preview.png)

Inspired by the pill in [Smooth](https://github.com/fursonek/smooth), a shell for Windows; no code from it is used.

## What it does

- **The pill** shows music (with a wave that follows the sound), a timer or Pomodoro phase, the next event in the hour
  before it, volume changes, notifications, a new picture in `~/Pictures`, and a red icon while a microphone or camera is in
  use. Idle, it shows the temperature.
- **Timers and Pomodoro:** `timer 10`, `focus 25` (notifications silenced until it ends), or `pomo` for focus, break and a
  long break after every fourth focus, each phase starting the next. A sound plays when one ends.
- **Quick switches** for Silence, Night Light, Stay Awake and screen recording, a volume slider, and quiet hours that silence
  notifications between two times.
- **Apps:** every open window with a live preview. Click to go to it, middle click or ✕ to close it. "Move to" 1–5
  sends it there, and the number it is on now is lit. Apps you used lately are listed below, ready to start again.
- **Inbox:** what Omarchy's notifications showed lately. Highlight one and press Enter to read it in full; Shift+Enter goes to the window it came from (matched by the session title in the notification, else the sending app).
- **Calendar:** a month, Monday first, with a dot on days that have something. Your own events plus any `.ics` calendars.
- **Stats:** memory, processor, disk, the weather with a three-day forecast, AI usage limits, GitHub contributions and screen time.
- **Claude Code:** a dot on the pill while it works, red when it needs your permission.
- **Alt+Tab** with live previews of your windows.
- **Settings:** °C or °F, what the idle pill shows, sounds, quiet hours, which tabs you see.
- Up and Down highlight an item in a tab and Enter opens it; Left and Right change tab. English, Spanish, Portuguese,
  French and German.

| Calendar | Stats | Wallpaper | Settings |
|---|---|---|---|
| ![](docs/calendar.png) | ![](docs/stats.png) | ![](docs/wallpaper.png) | ![](docs/settings.png) |

## Requirements

Omarchy with its shell (Quickshell), and:

| Needs | For |
|---|---|
| `python3`, `jq`, `curl` | calendar, weather, AI usage (all come with Omarchy) |
| `gh`, signed in with `gh auth login` | the GitHub contributions graph (optional) |
| `pw-play` and the freedesktop sounds | the end-of-timer sound (optional) |
| Claude Code | the activity dot (optional) |

Nothing is downloaded or run from anywhere but this repository.

## Install

```bash
omarchy plugin add https://github.com/LeeBooth269/omarchy-pillbox --enable
python3 ~/.config/omarchy/plugins/leebooth269.pillbox/install.py
```

`install.py` puts the pill on your bar and adds the Alt+Tab binding to `~/.config/hypr/bindings.lua`. Every file it edits is
backed up next to itself first (`*.bak.<time>`), written as a whole new copy that replaces the old one in one step (it
stops without writing if something else changed the file meanwhile), and it is safe to run again.

**Claude Code dot (optional).** `install.py --claude-hooks` also adds hooks to `~/.claude/settings.json`. They run a small
script on each Claude Code prompt, tool use and stop, so they are never added unless you ask. Once added, later runs keep them
up to date. Update with `omarchy plugin update leebooth269.pillbox`, then run
`install.py` again.

**Glass bar (optional).** `install.py --glass-bar` also swaps the bar for a copy that draws floating, blurred islands.
It clones your own Omarchy bar and patches the copy, so a cloned bar does not follow Omarchy's updates: run
`install.py` again after one. `omarchy bar reset` goes back to the stock bar.

## Remove

```bash
python3 ~/.config/omarchy/plugins/leebooth269.pillbox/install.py --undo
omarchy plugin remove leebooth269.pillbox
```

`--undo` takes the pill off the bar and removes the key bindings and the Claude Code hooks (and the glass bar, if you
installed it). Your timer, to-dos and settings stay in `~/.local/state/omarchy-pillbox`; delete that folder too if you want
them gone.

## What it touches, and what it asks the network

Files edited by `install.py`: `~/.config/omarchy/shell.json` and `~/.config/hypr/bindings.lua`, and, only with
`--claude-hooks`, `~/.claude/settings.json`.

State lives in `~/.local/state/omarchy-pillbox` and your calendar list in `~/.config/omarchy-pillbox/calendars`.

| Reaches | When | Why |
|---|---|---|
| `wttr.in` | every 15 minutes while the pill is on a bar | weather for the place from `omarchy-weather-location` (the same place name Omarchy's own weather sends) |
| GitHub, through `gh api` | every 15 minutes | your own contributions graph, only if `gh` is signed in |
| Your calendar addresses | when you open the Calendar tab, and every few minutes for the next event | only the addresses you list yourself |

AI usage is read from files Omarchy already keeps (`~/.local/state/omarchy/agents/usage/`), so Pillbox asks no AI service for
anything. The Claude Code hooks (`agent/hook.sh`) only create an empty file per session in
`~/.local/state/omarchy-pillbox/agents/`. Screen time counts the focused app while you are active, keeps seven days, and
never leaves your machine. Login codes are left to Omarchy's own notification pop-up, which blanks them before saving, so
Pillbox never sees them.

## Using it

| On the pill | Does |
|---|---|
| Left click | Open the panel |
| Right click | Pause or resume the timer, else play or pause the music; dismisses a finished timer |
| Middle click | Next track |

`Super+Alt+P` opens the panel ready to type. Type into the box:

| Type | Does |
|---|---|
| `Dentist at 3pm tomorrow`, `Lunch friday 12:30`, `Call mum in 2 hours` | adds an event |
| `timer 10` | starts a timer |
| `focus 25` | a timer with notifications silenced until it ends |
| `pomo`, `pomo 50/10/20` | Pomodoro rounds: focus/break/long break minutes, default 25/5/15 |
| `yt lo-fi`, `gh rust`, `g weather` | searches YouTube, GitHub or Google |
| `w amazon.co.uk` | opens a web address |
| anything else, or `todo …` | adds a to-do |

Drop files on the pill to park them, then drag them from the panel into another program. Alt+Tab: hold Alt and press Tab to
move, release Alt to switch, Escape to stay.

From a terminal or a key binding, `omarchy-shell leebooth269.pillbox <command>`:
`panel`, `apps`, `inbox`, `calendarTab`, `stats`, `wallpaper`, `settingsTab` (open a tab), `start 10`, `toggle`, `cancel`,
`pomodoro 25 5 15`, `skip`, `run "focus 25"`, `todo "Buy milk"`.

### Calendar

Put one `.ics` address or file path per line in `~/.config/omarchy-pillbox/calendars`. The file stays outside the repository
because such addresses are secret. Repeating events work in their simple forms (daily, weekly with days, monthly, yearly,
with count, until and exceptions); moved single occurrences and rules like "second Tuesday" do not.

### Claude Code

A dot shows while a Claude Code session is working, and turns red with a notice when it stops to ask for permission.
Needs `install.py --claude-hooks` (see Install). Switch the dot off in Settings. Remove the hooks with `install.py --undo`.

## Develop

```bash
for t in tests/*.test.js; do node $t; done
for t in tests/test_*.py; do python3 -I $t; done
omarchy plugin validate .
```

After changing a QML file, run `omarchy restart shell`. Translations are flat JSON files in `i18n/`; a test checks that
each has the English keys and placeholders. `omarchy agent look plugin` renders the plugin for a visual check.

## License

MIT, see [LICENSE](LICENSE).
