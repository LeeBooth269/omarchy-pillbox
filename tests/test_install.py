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
        self.assertEqual(entries, [{"id": "leebooth269.pillbox"}])

    def test_retired_islands_are_removed(self):
        config = {"bar": {"layout": {
            "left": [{"id": "x"}, {"id": "leebooth269.pillbox", "show": "apps"}, {"id": "leebooth269.pillbox", "show": "stats"}],
            "centerEnd": [{"id": "leebooth269.pillbox"}],
            "right": [{"id": "leebooth269.pillbox", "show": "wallpaper"}],
        }}}
        install.add_islands(config)
        self.assertEqual(config["bar"]["layout"], {"left": [{"id": "x"}], "centerEnd": [{"id": "leebooth269.pillbox"}], "right": []})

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

    def test_old_name_is_replaced(self):
        old = "lrdb.pill"
        config = {"bar": {"layout": {"left": [{"id": "x"}, {"id": old}, {"id": old, "show": "stats"}], "centerEnd": [{"id": old}]}}}
        install.add_islands(config)
        entries = [e for s in config["bar"]["layout"].values() for e in s]
        self.assertEqual(sorted(e["id"] for e in entries), ["leebooth269.pillbox", "x"])
        text = f'-- mine\npcall(dofile, os.getenv("HOME") .. "/.config/omarchy/plugins/{old}/hypr/bindings.lua")\n'
        after = install.add_lines(text)
        self.assertNotIn(old, after)
        self.assertIn("-- mine", after)
        self.assertEqual(after.count("pillbox/hypr"), 2)
        settings = {"hooks": {"Stop": [{"hooks": [{"type": "command", "command": f"'/h/plugins/{old}/agent/hook.sh' end"}]},
                                       {"hooks": [{"type": "command", "command": "other"}]}]}}
        install.add_agent_hooks(settings)
        commands = [h["command"] for g in settings["hooks"]["Stop"] for h in g["hooks"]]
        self.assertEqual(len(commands), 2)
        self.assertIn("other", commands)
        self.assertNotIn(f"'/h/plugins/{old}/agent/hook.sh' end", commands)

    def test_state_folders_move_once(self):
        import tempfile
        with tempfile.TemporaryDirectory() as home:
            old = os.path.join(home, ".local/state/omarchy-pill")
            os.makedirs(old)
            with open(os.path.join(old, "todos.json"), "w") as handle:
                handle.write("[]")
            install.migrate_dirs(home)
            self.assertTrue(os.path.exists(os.path.join(home, ".local/state/omarchy-pillbox/todos.json")))
            self.assertFalse(os.path.exists(old))
            os.makedirs(old)  # a stray old folder never overwrites the new one
            install.migrate_dirs(home)
            self.assertTrue(os.path.exists(old))


if __name__ == "__main__":
    unittest.main()
