#!/usr/bin/env python3
"""Set up everything on this device: key bindings, islands on the bar, islands bar.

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
SHELL = os.path.join(HOME, ".config/omarchy/shell.json")
HERE = os.path.dirname(os.path.abspath(__file__))
ID = "lrdb.pill"

LINES = [
    f'pcall(dofile, os.getenv("HOME") .. "/.config/omarchy/plugins/{ID}/hypr/{name}.lua")'
    for name in ("bindings", "islands")
]
# (section, island) in the order they should appear
ISLANDS = [("left", "apps"), ("left", "stats"), ("right", "wallpaper")]


def add_lines(text):
    missing = [line for line in LINES if line not in text]
    return text + "".join(f"\n{line}" for line in missing) + ("\n" if missing else "")


def add_islands(config):
    """Add the pill and any missing island to the bar layout, in place."""
    layout = config["bar"]["layout"]
    entries = [e for section in layout.values() for e in section if e.get("id") == ID]
    if not any(not e.get("show") for e in entries):
        layout.setdefault("centerEnd", []).append({"id": ID})
    for section, show in ISLANDS:
        if not any(e.get("show") == show for e in entries):
            layout.setdefault(section, []).append({"id": ID, "show": show})
    return config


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
    subprocess.run(["omarchy", "plugin", "enable", ID], check=False)
    rewrite(SHELL, shell_config)
    rewrite(BINDINGS, add_lines)
    subprocess.run([sys.executable, os.path.join(HERE, "bar/islands.py")], check=True)
    subprocess.run(["hyprctl", "reload"], check=True)
    subprocess.run(["hyprctl", "configerrors"], check=True)


if __name__ == "__main__":
    main()
