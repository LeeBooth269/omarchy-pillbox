-- Blur what is behind the bar's islands. The clear gaps between them stay sharp.
hl.layer_rule({ match = { namespace = "^omarchy-bar$" }, blur = true, ignore_alpha = 0.3 })
