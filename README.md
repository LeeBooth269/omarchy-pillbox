# Pill

An Omarchy bar plugin: one pill showing what's playing or a running timer, which opens into a panel.
Inspired by the pill in [Smooth](https://github.com/fursonek/smooth), a shell for Windows; no code from it is used.

## Install

```bash
omarchy plugin add <this repo's git URL> --enable
```

Update later with `omarchy plugin update lrdb.pill`.

## Use

| On the pill | Does |
|---|---|
| Left click | Open the panel: player, seek bar, timer |
| Right click | Pause or resume the timer, else play or pause; dismisses a finished timer |
| Middle click | Next track |

From a terminal or keybinding:

```bash
omarchy-shell lrdb.pill start 10   # minutes
omarchy-shell lrdb.pill toggle
omarchy-shell lrdb.pill cancel
```

## Develop

```bash
node tests/timer.test.js
omarchy plugin validate .
```

After changing `Service.qml`, run `omarchy restart shell`.
