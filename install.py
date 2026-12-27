#!/usr/bin/env python3
"""Set up everything on this device: key bindings, the pill on the bar, islands bar, Claude Code hooks.

Safe to run again. Both edited files are backed up first.
"""
import json
import os
import shutil
import subprocess
import sys
import time

HOME = os.path.expanduser("~")
BINDINGS = os.path.join(HOME, ".config/hypr/bindings.lua")
CLAUDE = os.path.join(HOME, ".claude/settings.json")
SHELL = os.path.join(HOME, ".config/omarchy/shell.json")
HERE = os.path.dirname(os.path.abspath(__file__))
ID = "leebooth269.pillbox"
# What this plugin was called before, so an update from it leaves nothing behind.
OLD_ID = "lrdb.pill"
OLD_DIRS = [(".local/state/omarchy-pill", ".local/state/omarchy-pillbox"), (".config/omarchy-pill", ".config/omarchy-pillbox")]

LINES = [
    f'pcall(dofile, os.getenv("HOME") .. "/.config/omarchy/plugins/{ID}/hypr/{name}.lua")'
    for name in ("bindings", "islands")
]
# Earlier versions put these on the bar as separate widgets; they are tabs of the pill now.
RETIRED = {"apps", "stats", "wallpaper"}


def migrate_dirs(home=HOME):
    """Keep your timer, to-dos, settings and calendars under the new name."""
    for old, new in OLD_DIRS:
        old, new = os.path.join(home, old), os.path.join(home, new)
        if os.path.isdir(old) and not os.path.exists(new):
            shutil.move(old, new)


def add_lines(text):
    text = "".join(line for line in text.splitlines(True) if f"plugins/{OLD_ID}/" not in line)
    missing = [line for line in LINES if line not in text]
    return text + "".join(f"\n{line}" for line in missing) + ("\n" if missing else "")


def add_islands(config):
    """Put one pill on the bar, and take the retired separate islands off it, in place."""
    layout = config["bar"]["layout"]
    for section, entries in layout.items():
        layout[section] = [e for e in entries if e.get("id") != OLD_ID and not (e.get("id") == ID and e.get("show") in RETIRED)]
    if not any(e.get("id") == ID for section in layout.values() for e in section):
        layout.setdefault("centerEnd", []).append({"id": ID})
    return config


# Claude Code events and what each tells the pill. Notification is only the permission prompt:
# the one that fires after a minute of idling would claim it is waiting for you when it is merely done.
HOOKS = [
    ("UserPromptSubmit", None, "working"),
    ("PostToolUse", None, "working-if-waiting"),
    ("Notification", "permission_prompt", "waiting"),
    ("Stop", None, "end"),
    ("SessionEnd", None, "end"),
]


def hook_command(state):
    return f"'{os.path.join(HERE, 'agent', 'hook.sh')}' {state}"


def add_agent_hooks(settings):
    """Add the pill's Claude Code hooks next to whatever is there, once, in place."""
    hooks = settings.setdefault("hooks", {})
    for event in list(hooks):  # the old name's hooks point at a folder that is gone
        for group in hooks[event]:
            group["hooks"] = [h for h in group.get("hooks", []) if f"/{OLD_ID}/agent/hook.sh" not in h.get("command", "")]
        hooks[event] = [g for g in hooks[event] if g.get("hooks")]
        if not hooks[event]:
            del hooks[event]
    for event, matcher, state in HOOKS:
        groups = hooks.setdefault(event, [])
        command = hook_command(state)
        if any(h.get("command") == command for g in groups for h in g.get("hooks", [])):
            continue
        group = {"hooks": [{"type": "command", "command": command, "timeout": 5}]}
        if matcher:
            group["matcher"] = matcher
        groups.append(group)
    return settings


def claude_settings(text):
    before = json.loads(text)
    after = add_agent_hooks(json.loads(text))
    return text if after == before else json.dumps(after, indent=2) + "\n"


def rewrite(path, change):
    with open(path) as handle:
        before = handle.read()
    after = change(before)
    if after != before:
        shutil.copy(path, f"{path}.bak.{int(time.time())}")
        with open(path, "w") as handle:
            handle.write(after)


def shell_config(text):
    before = json.loads(text)
    after = add_islands(json.loads(text))
    return text if after == before else json.dumps(after, indent=2) + "\n"


def main():
    if not os.path.exists(SHELL):  # not customised yet: start from Omarchy's default
        os.makedirs(os.path.dirname(SHELL), exist_ok=True)
        shutil.copy(os.path.join(os.environ.get("OMARCHY_PATH", "/usr/share/omarchy"), "config/omarchy/shell.json"), SHELL)
    migrate_dirs()
    subprocess.run(["omarchy", "plugin", "enable", ID], check=False)
    rewrite(SHELL, shell_config)
    rewrite(BINDINGS, add_lines)
    if os.path.exists(CLAUDE):  # Claude Code, when it is installed: the pill shows what it is doing
        rewrite(CLAUDE, claude_settings)
    subprocess.run([sys.executable, os.path.join(HERE, "bar/islands.py")], check=True)
    subprocess.run(["hyprctl", "reload"], check=True)
    subprocess.run(["hyprctl", "configerrors"], check=True)


if __name__ == "__main__":
    main()
