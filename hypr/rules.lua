-- Window rules for the sidebar rice.

-- Tile Steam instead of Omarchy's default floating 1100x700 window.
o.window("steam", { tile = true })

-- Games in "fullscreen windowed" mode are just screen-sized borderless windows,
-- so the sidebar (Top layer) stays over them. Make them real fullscreen.
o.window("^cs2$", { fullscreen = true })

-- Games run through Steam (Proton) ask for focus whenever they lose it, which
-- pulled a hidden fullscreen game straight back over the app just opened.
-- They still get focus when opened, or picked in the sidebar.
o.window("^steam_app_", { focus_on_activate = false })
