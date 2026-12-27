#!/usr/bin/env python3
"""Set up Pillbox on this device: the pill on the bar, the Alt+Tab binding, Claude Code hooks.

    python3 install.py               set up (safe to run again; edited files are backed up first)
    python3 install.py --glass-bar   also replace the bar with floating glass islands (bar/islands.py)
    python3 install.py --claude-hooks  also add Claude Code hooks so the pill shows what Claude is doing
    python3 install.py --undo        reverse all of it
"""
import getpass
import json
import os
import shutil
import subprocess
import sys
import tempfile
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

def hypr_line(name):
    return f'pcall(dofile, os.getenv("HOME") .. "/.config/omarchy/plugins/{ID}/hypr/{name}.lua")'


GLASS_BAR = os.path.join(HOME, f".config/omarchy/plugins/{getpass.getuser()}.bar/Bar.qml")
# Earlier versions put these on the bar as separate widgets; they are tabs of the pill now.
RETIRED = {"apps", "stats", "wallpaper"}


def migrate_dirs(home=HOME):
    """Keep your timer, to-dos, settings and calendars under the new name.

    Merged file by file: the shell may already have made the new folder, so a file is moved when the new
    folder has none of that name, and the old folder is only removed once it is empty.
    """
    for old, new in OLD_DIRS:
        old, new = os.path.join(home, old), os.path.join(home, new)
        if not os.path.isdir(old):
            continue
        for root, _, names in os.walk(old):
            target = os.path.join(new, os.path.relpath(root, old))
            os.makedirs(target, exist_ok=True)
            for name in names:
                if not os.path.exists(os.path.join(target, name)):
                    shutil.move(os.path.join(root, name), os.path.join(target, name))
        for root, dirs, names in os.walk(old, topdown=False):
            if not os.listdir(root):
                os.rmdir(root)


def has_glass_bar():
    try:
        with open(GLASS_BAR) as handle:
            return "pill-islands" in handle.read()
    except OSError:
        return False


def add_lines(text, glass=False):
    text = "".join(line for line in text.splitlines(True) if f"plugins/{OLD_ID}/" not in line)
    missing = [line for line in [hypr_line("bindings")] + ([hypr_line("islands")] if glass else []) if line not in text]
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


def is_ours(command):
    return f"/{ID}/agent/hook.sh" in command or f"/{OLD_ID}/agent/hook.sh" in command


def remove_agent_hooks(settings):
    """Take the pill's Claude Code hooks out, and leave every other hook alone."""
    hooks = settings.get("hooks", {})
    for event in list(hooks):
        for group in hooks[event]:
            group["hooks"] = [h for h in group.get("hooks", []) if not is_ours(h.get("command", ""))]
        hooks[event] = [g for g in hooks[event] if g.get("hooks")]
        if not hooks[event]:
            del hooks[event]
    if not hooks:
        settings.pop("hooks", None)
    return settings


def remove_islands(config):
    """Take the pill off the bar, in place."""
    layout = config["bar"]["layout"]
    for section, entries in layout.items():
        layout[section] = [e for e in entries if e.get("id") not in (ID, OLD_ID)]
    return config


def remove_lines(text):
    kept = "".join(line for line in text.splitlines(True) if f"plugins/{ID}/" not in line and f"plugins/{OLD_ID}/" not in line)
    return kept if kept == text or not kept.strip() else kept.rstrip("\n") + "\n"


def undo_json(change):
    def apply(text):
        before = json.loads(text)
        after = change(json.loads(text))
        return text if after == before else json.dumps(after, indent=2) + "\n"
    return apply


def claude_settings(text):
    before = json.loads(text)
    after = add_agent_hooks(json.loads(text))
    return text if after == before else json.dumps(after, indent=2) + "\n"


def has_agent_hooks(text):
    """True when the pill's hooks (or the old name's) are already in this Claude Code settings text."""
    return f"/{ID}/agent/hook.sh" in text or f"/{OLD_ID}/agent/hook.sh" in text


def rewrite(path, change):
    """Edit a file safely: back it up, write a complete new copy beside it, then swap it in.

    The swap is one step, so an interruption leaves either the old file or the new one, never half of one.
    If something else edited the file while this ran, nothing is changed and the run stops.
    """
    path = os.path.realpath(path)  # a symlinked dotfile is edited where it lives
    with open(path) as handle:
        before = handle.read()
    after = change(before)
    if after == before:
        return
    shutil.copy2(path, f"{path}.bak.{int(time.time())}")
    fd, temp = tempfile.mkstemp(dir=os.path.dirname(path), prefix=".pillbox-")
    try:
        with os.fdopen(fd, "w") as handle:
            handle.write(after)
            handle.flush()
            os.fsync(handle.fileno())
        shutil.copymode(path, temp)
        with open(path) as handle:
            if handle.read() != before:
                raise SystemExit(f"{path} changed while it was being edited: nothing was written. Run install.py again.")
        os.replace(temp, path)
    finally:
        if os.path.exists(temp):
            os.remove(temp)


def shell_config(text):
    before = json.loads(text)
    after = add_islands(json.loads(text))
    return text if after == before else json.dumps(after, indent=2) + "\n"


def undo():
    """Put things back: the stock bar, no pill on it, no key bindings, no Claude Code hooks.

    Edited files are backed up first. Your timer, to-dos and settings in ~/.local/state/omarchy-pillbox stay;
    delete that folder too if you want them gone, then `omarchy plugin remove leebooth269.pillbox`.
    """
    if os.path.exists(SHELL):
        rewrite(SHELL, undo_json(remove_islands))
    if os.path.exists(BINDINGS):
        rewrite(BINDINGS, remove_lines)
    if os.path.exists(CLAUDE):
        rewrite(CLAUDE, undo_json(remove_agent_hooks))
    if has_glass_bar():  # never reset a bar of yours that this did not make
        subprocess.run([sys.executable, os.path.join(HERE, "bar/islands.py"), "--undo"], check=False)
    subprocess.run(["hyprctl", "reload"], check=False)
    subprocess.run(["omarchy", "restart", "shell"], check=False)


def main():
    if "--undo" in sys.argv:
        undo()
        return
    glass = "--glass-bar" in sys.argv or has_glass_bar()
    if not os.path.exists(SHELL):  # not customised yet: start from Omarchy's default
        os.makedirs(os.path.dirname(SHELL), exist_ok=True)
        shutil.copy(os.path.join(os.environ.get("OMARCHY_PATH", "/usr/share/omarchy"), "config/omarchy/shell.json"), SHELL)
    migrate_dirs()
    subprocess.run(["omarchy", "plugin", "enable", ID], check=False)
    rewrite(SHELL, shell_config)
    if os.path.exists(BINDINGS):  # Omarchy creates it; without it there is nothing to add the key bindings to
        rewrite(BINDINGS, lambda text: add_lines(text, glass))
    else:
        print(f"{BINDINGS} not found: skipped the key bindings", file=sys.stderr)
    # Claude Code hooks run a script in every future session, so they are opt-in: asked for with
    # --claude-hooks, or kept up to date when an earlier run already added them.
    if os.path.exists(CLAUDE):
        with open(CLAUDE) as handle:
            already = has_agent_hooks(handle.read())
        if "--claude-hooks" in sys.argv or already:
            rewrite(CLAUDE, claude_settings)
    elif "--claude-hooks" in sys.argv:
        print(f"{CLAUDE} not found: Claude Code is not set up here, so no hooks were added", file=sys.stderr)
    if glass or has_glass_bar():  # an update refreshes a glass bar that is already there
        subprocess.run([sys.executable, os.path.join(HERE, "bar/islands.py")], check=True)
    subprocess.run(["hyprctl", "reload"], check=True)
    subprocess.run(["hyprctl", "configerrors"], check=True)


if __name__ == "__main__":
    main()
