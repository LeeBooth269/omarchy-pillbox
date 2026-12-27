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

    def test_one_pill_is_added_once(self):
        config = {"bar": {"layout": {"left": [], "right": []}}}
        install.add_islands(config)
        install.add_islands(config)
        entries = [e for s in config["bar"]["layout"].values() for e in s]
        self.assertEqual(entries, [{"id": "lrdb.pill"}])

    def test_retired_islands_are_removed(self):
        config = {"bar": {"layout": {
            "left": [{"id": "x"}, {"id": "lrdb.pill", "show": "apps"}, {"id": "lrdb.pill", "show": "stats"}],
            "centerEnd": [{"id": "lrdb.pill"}],
            "right": [{"id": "lrdb.pill", "show": "wallpaper"}],
        }}}
        install.add_islands(config)
        self.assertEqual(config["bar"]["layout"], {"left": [{"id": "x"}], "centerEnd": [{"id": "lrdb.pill"}], "right": []})

    def test_agent_hooks_are_added_once_and_keep_others(self):
        settings = {"hooks": {"SessionStart": [{"hooks": [{"type": "command", "command": "mine"}]}]}, "theme": "dark"}
        install.add_agent_hooks(settings)
        install.add_agent_hooks(settings)
        self.assertEqual(settings["theme"], "dark")
        self.assertEqual(len(settings["hooks"]["SessionStart"]), 1)
        for event in ("UserPromptSubmit", "PostToolUse", "Notification", "Stop", "SessionEnd"):
            self.assertEqual(len(settings["hooks"][event]), 1, event)
        self.assertEqual(settings["hooks"]["Notification"][0]["matcher"], "permission_prompt")
        self.assertIn("working", settings["hooks"]["UserPromptSubmit"][0]["hooks"][0]["command"])

    def test_claude_settings_text_unchanged_when_done(self):
        once = install.claude_settings("{}")
        self.assertEqual(install.claude_settings(once), once)


if __name__ == "__main__":
    unittest.main()
