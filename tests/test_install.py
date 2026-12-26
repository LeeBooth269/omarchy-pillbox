# Run with: python3 tests/test_install.py
import os
import sys
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
import install


class Install(unittest.TestCase):
    def test_lines_are_added_once(self):
        once = install.add_lines("-- mine\n")
        self.assertEqual(install.add_lines(once), once)
        self.assertEqual(once.count("pcall"), 2)

    def test_islands_are_added_once(self):
        config = {"bar": {"layout": {"left": [], "right": []}}}
        install.add_islands(config)
        install.add_islands(config)
        entries = [e for s in config["bar"]["layout"].values() for e in s]
        self.assertEqual(sorted(e.get("show", "") for e in entries), ["", "apps", "stats", "wallpaper"])


if __name__ == "__main__":
    unittest.main()
