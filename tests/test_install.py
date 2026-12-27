# Run with: python3 tests/test_install.py
import json
import os
import sys
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
import install


class Install(unittest.TestCase):
    def test_lines_are_added_once(self):
        once = install.add_lines("-- mine\n")
        self.assertEqual(install.add_lines(once), once)
        self.assertEqual(once.count("pcall"), 1)
        glass = install.add_lines(once, glass=True)
        self.assertEqual(glass.count("pcall"), 2)
        self.assertEqual(install.add_lines(glass, glass=True), glass)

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
        self.assertEqual(after.count("pillbox/hypr"), 1)
        settings = {"hooks": {"Stop": [{"hooks": [{"type": "command", "command": f"'/h/plugins/{old}/agent/hook.sh' end"}]},
                                       {"hooks": [{"type": "command", "command": "other"}]}]}}
        install.add_agent_hooks(settings)
        commands = [h["command"] for g in settings["hooks"]["Stop"] for h in g["hooks"]]
        self.assertEqual(len(commands), 2)
        self.assertIn("other", commands)
        self.assertNotIn(f"'/h/plugins/{old}/agent/hook.sh' end", commands)

    def test_state_folders_merge_file_by_file(self):
        import tempfile
        with tempfile.TemporaryDirectory() as home:
            def write(path, text):
                os.makedirs(os.path.dirname(path), exist_ok=True)
                with open(path, "w") as handle:
                    handle.write(text)
            old = os.path.join(home, ".local/state/omarchy-pill")
            new = os.path.join(home, ".local/state/omarchy-pillbox")
            write(os.path.join(old, "todos.json"), '["milk"]')
            write(os.path.join(old, "screen.json"), "old")
            write(os.path.join(old, "agents/a.working"), "")
            write(os.path.join(new, "screen.json"), "new")  # the shell got there first
            install.migrate_dirs(home)
            read = lambda p: open(os.path.join(new, p)).read()
            self.assertEqual(read("todos.json"), '["milk"]')
            self.assertEqual(read("screen.json"), "new")  # an existing file is never overwritten
            self.assertTrue(os.path.exists(os.path.join(new, "agents/a.working")))
            self.assertTrue(os.path.exists(os.path.join(old, "screen.json")))  # so nothing is lost: it stays behind
            os.remove(os.path.join(old, "screen.json"))
            install.migrate_dirs(home)
            self.assertFalse(os.path.exists(old))

    def test_undo_removes_only_ours(self):
        config = {"bar": {"layout": {"left": [{"id": "x"}, {"id": "leebooth269.pillbox"}], "centerEnd": [{"id": "lrdb.pill", "show": "stats"}]}}}
        install.remove_islands(config)
        self.assertEqual(config["bar"]["layout"], {"left": [{"id": "x"}], "centerEnd": []})
        text = install.add_lines("-- mine\n")
        self.assertEqual(install.remove_lines(text), "-- mine\n")
        settings = {"hooks": {"SessionStart": [{"hooks": [{"type": "command", "command": "mine"}]}]}, "theme": "dark"}
        install.add_agent_hooks(settings)
        install.remove_agent_hooks(settings)
        self.assertEqual(settings, {"hooks": {"SessionStart": [{"hooks": [{"type": "command", "command": "mine"}]}]}, "theme": "dark"})
        bare = {"theme": "dark"}
        install.add_agent_hooks(bare)
        install.remove_agent_hooks(bare)
        self.assertEqual(bare, {"theme": "dark"})

    def test_installing_into_omarchys_default_config(self):
        path = os.path.join(os.environ.get("OMARCHY_PATH", "/usr/share/omarchy"), "config/omarchy/shell.json")
        if not os.path.exists(path):
            self.skipTest("no Omarchy default config here")
        with open(path) as handle:
            text = handle.read()
        after = install.shell_config(text)
        self.assertIn("leebooth269.pillbox", after)
        self.assertEqual(install.shell_config(after), after)

    def test_rewrite_is_atomic_and_keeps_mode_and_symlinks(self):
        import tempfile
        with tempfile.TemporaryDirectory() as folder:
            real = os.path.join(folder, "real.json")
            link = os.path.join(folder, "link.json")
            with open(real, "w") as handle:
                handle.write("old")
            os.chmod(real, 0o600)
            os.symlink(real, link)
            install.rewrite(link, lambda text: text + " new")
            self.assertTrue(os.path.islink(link))
            self.assertEqual(open(real).read(), "old new")
            self.assertEqual(os.stat(real).st_mode & 0o777, 0o600)
            self.assertEqual([n for n in os.listdir(folder) if n.startswith(".pillbox-")], [])
            self.assertEqual(len([n for n in os.listdir(folder) if ".bak." in n]), 1)

    def test_rewrite_stops_if_the_file_changed_meanwhile(self):
        import tempfile
        with tempfile.TemporaryDirectory() as folder:
            path = os.path.join(folder, "f.json")
            with open(path, "w") as handle:
                handle.write("one")

            def change(text):
                with open(path, "w") as handle:  # someone else edits it mid-run
                    handle.write("theirs")
                return "mine"
            with self.assertRaises(SystemExit):
                install.rewrite(path, change)
            self.assertEqual(open(path).read(), "theirs")
            self.assertEqual([n for n in os.listdir(folder) if n.startswith(".pillbox-")], [])

    def test_hooks_are_detected_but_not_added_on_their_own(self):
        settings = {"theme": "dark"}
        self.assertFalse(install.has_agent_hooks(json.dumps(settings)))
        install.add_agent_hooks(settings)
        self.assertTrue(install.has_agent_hooks(json.dumps(settings)))
        self.assertTrue(install.has_agent_hooks('{"x": "/lrdb.pill/agent/hook.sh"}'))


if __name__ == "__main__":
    unittest.main()
