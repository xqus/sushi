local keyboard = require("default.hypr.keyboard")

-- Essential application bindings.
o.bind("SUPER + RETURN", "Terminal", o.launch_terminal())
o.bind("SUPER + SHIFT + RETURN", "Browser", { sushi = "browser" })
o.bind("SUPER + SHIFT + F", "File manager", { sushi = "files" })
o.bind("SUPER + ALT + SHIFT + F", "File manager (cwd)", { sushi = "files-cwd" })
o.bind("SUPER + SHIFT + B", "Browser", { sushi = "browser" })
o.bind("SUPER + SHIFT + ALT + B", "Browser (private)", { sushi = "browser --private" })
o.bind("SUPER + SHIFT + N", "Editor", { sushi = "editor" })

if o.preinstalled_bindings_enabled() then
  -- Bindings for preinstalled Sushi applications, TUIs, and web apps.
  o.bind("SUPER + ALT + RETURN", "Tmux", { sushi = "terminal-tmux" })
  o.bind("SUPER + CTRL + RETURN", "Herdr", { sushi = "terminal-herdr" })
  o.bind("SUPER + SHIFT + Q", "Calculator", "omacalc")
  o.bind("XF86Calculator", "Calculator", "omacalc")
  o.bind("SUPER + SHIFT + ALT + M", "Music TUI", { tui = "cliamp", focus = true })
  if o.cmd_present("lazydocker") then
    o.bind("SUPER + SHIFT + D", "Docker", { tui = "sushi-launch-docker-tui" })
  end
  o.bind("SUPER + SHIFT + O", "Obsidian", { launch = "obsidian", focus = "^obsidian$" })
  o.bind("SUPER + SHIFT + W", "Omawrite", { launch = "omawrite" })
  o.bind("SUPER + SHIFT + " .. keyboard.key("SLASH"), "Passwords", { sushi = "1password" })

  -- Hotkeys for apps and web apps whose services depend on the region
  -- (docs/regions.md).
  require("default.hypr.require_optional").module("default.hypr.bindings.regions." .. o.region())
end
