# Run with: python3 tests/test_islands.py  (needs Omarchy installed)
import os
import sys
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "bar"))
import islands

STOCK = os.path.join(os.environ.get("OMARCHY_PATH", "/usr/share/omarchy"), "shell/plugins/bar/Bar.qml")


class Islands(unittest.TestCase):
    def test_applies_to_this_omarchy(self):
        with open(STOCK) as handle:
            self.assertIn(islands.MARK, islands.patched(handle.read()))

    def test_refuses_an_unknown_bar(self):
        with self.assertRaises(ValueError):
            islands.patched("Item {}")


if __name__ == "__main__":
    unittest.main()
