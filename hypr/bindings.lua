-- Alt+Tab opens the Pill window switcher; releasing Alt goes to the chosen window.
hl.unbind("ALT + TAB")
hl.unbind("ALT + SHIFT + TAB")
hl.bind("ALT + TAB", hl.dsp.global("omarchy-pill:next"), { description = "Window switcher", repeating = true })
hl.bind("ALT + SHIFT + TAB", hl.dsp.global("omarchy-pill:previous"), { description = "Window switcher, backwards", repeating = true })
hl.bind("SUPER + ALT + P", hl.dsp.exec_cmd("omarchy-shell lrdb.pill command"), { description = "Pill: type a command" })
-- transparent: still fires after Tab has triggered its own binding in between.
-- ignore_mods: still fires with Shift held. With the switcher closed it does nothing.
hl.bind("ALT + Alt_L", hl.dsp.global("omarchy-pill:commit"),
  { release = true, non_consuming = true, transparent = true, ignore_mods = true })
