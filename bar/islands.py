#!/usr/bin/env python3
"""Turn Omarchy's bar into floating glass islands.

Clones the installed omarchy.bar and patches the copy, so it matches the Omarchy
version on this device. Run again after `bar/islands.py --undo` to pick up an
updated bar. `omarchy bar reset` returns to the stock bar at any time.
"""
import getpass
import os
import subprocess
import sys

ID = f"{getpass.getuser()}.bar"
BAR = os.path.expanduser(f"~/.config/omarchy/plugins/{ID}/Bar.qml")
MARK = "// pill-islands"

ISLAND = f'''  {MARK}
  component Island: Rectangle {{
    readonly property int pad: Style.space(6)
    height: root.barSize - Style.space(4)
    radius: height / 2
    color: Qt.rgba(root.background.r, root.background.g, root.background.b, 0.6)
    border.width: 1
    border.color: Qt.rgba(root.barForeground.r, root.barForeground.g, root.barForeground.b, 0.18)
  }}

  component CenterSections: Item {{'''

PATCHES = [
    # The strip itself becomes clear.
    ('color: root.transparent ? "transparent" : (root.glassy ? root.glassBackground : root.background)',
     'color: "transparent"'),
    ("  component CenterSections: Item {", ISLAND),
    ('''    ModuleList {
      id: beginList''',
     '''    Island {
      readonly property real content: beginList.width + centerBox.width + endList.width
      visible: !root.vertical && sections.active && content > 0
      x: centerBox.x - beginList.width - pad
      y: Math.round((sections.height - height) / 2)
      width: content + pad * 2
    }

    ModuleList {
      id: beginList'''),
    ('''        WidgetPool { id: horizontalPool }
''',
     '''        WidgetPool { id: horizontalPool }

        Island {
          visible: leftIsland.width > 0
          x: leftIsland.x - pad
          anchors.verticalCenter: parent.verticalCenter
          width: leftIsland.width + pad * 2
        }

        Island {
          visible: rightModules.width > 0
          x: rightModules.x - pad
          anchors.verticalCenter: parent.verticalCenter
          width: rightModules.width + pad * 2
        }
'''),
    ('''        LeftModules {
          window: barWindow
          pool: horizontalPool
''',
     '''        LeftModules {
          id: leftIsland
          window: barWindow
          pool: horizontalPool
'''),
]


def patched(source):
    """Return the patched bar, or raise if this Omarchy's bar looks different."""
    for old, new in PATCHES:
        if source.count(old) != 1:
            raise ValueError(f"expected exactly one match for: {old.strip().splitlines()[0]}")
        source = source.replace(old, new)
    return source


def run(*command):
    subprocess.run(command, check=True)


def main():
    if "--undo" in sys.argv:
        run("omarchy", "bar", "reset")
        run("omarchy", "plugin", "remove", ID, "--yes")
        return
    # Check the stock bar first, so nothing changes if the patch cannot apply.
    stock = os.path.join(os.environ.get("OMARCHY_PATH", "/usr/share/omarchy"), "shell/plugins/bar/Bar.qml")
    with open(stock) as handle:
        patched(handle.read())
    if not os.path.exists(BAR):
        run("omarchy", "plugin", "clone", "omarchy.bar")
    with open(BAR) as handle:
        source = handle.read()
    if MARK not in source:
        with open(BAR, "w") as handle:
            handle.write(patched(source))
    run("omarchy", "bar", "use", ID)
    run("omarchy", "restart", "shell")


if __name__ == "__main__":
    main()
