-- Alt+Tab opens the Pillbox window switcher; releasing Alt goes to the chosen window.
hl.unbind("ALT + TAB")
hl.unbind("ALT + SHIFT + TAB")
hl.bind("ALT + TAB", hl.dsp.global("omarchy-pillbox:next"), { description = "Window switcher", repeating = true })
hl.bind("ALT + SHIFT + TAB", hl.dsp.global("omarchy-pillbox:previous"), { description = "Window switcher, backwards", repeating = true })
hl.bind("SUPER + ALT + P", hl.dsp.exec_cmd("omarchy-shell leebooth269.pillbox command"), { description = "Pillbox: type a command" })
-- transparent: still fires after Tab has triggered its own binding in between.
-- ignore_mods: still fires with Shift held. With the switcher closed it does nothing.
hl.bind("ALT + Alt_L", hl.dsp.global("omarchy-pillbox:commit"),
  { release = true, non_consuming = true, transparent = true, ignore_mods = true })
