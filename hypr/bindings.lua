-- Alt+Tab opens the Pill window switcher; releasing Alt goes to the chosen window.
hl.unbind("ALT + TAB")
hl.unbind("ALT + SHIFT + TAB")
hl.bind("ALT + TAB", hl.dsp.global("omarchy-pill:next"), { description = "Window switcher", repeating = true })
hl.bind("ALT + SHIFT + TAB", hl.dsp.global("omarchy-pill:previous"), { description = "Window switcher, backwards", repeating = true })
hl.bind("SUPER + ALT + P", hl.dsp.exec_cmd("omarchy-shell lrdb.pill command"), { description = "Pill: type a command" })
hl.bind("ALT + Alt_L", hl.dsp.global("omarchy-pill:commit"), { release = true, non_consuming = true })
