-- Learn how to configure Hyprland: https://wiki.hypr.land/Configuring/Start/

-- Sushi's bootstrap keeps path setup out of this user config.
dofile((os.getenv("SUSHI_PATH") or "/usr/local/share/desktop") .. "/default/hypr/bootstrap.lua")

-- Disable all Sushi default bindings. Add your own in hypr/bindings.lua.
-- sushi_default_bindings = false
--
-- Or disable only bindings for Sushi's preinstalled apps/web apps while
-- keeping core window-manager bindings:
-- sushi_preinstalled_bindings = false
--
-- Disable Sushi's default touchpad gestures. Add your own in hypr/input.lua.
-- sushi_default_gestures = false

-- Load Sushi defaults.
require("default.hypr.sushi")

-- Put your personal overrides in these files. They're loaded after Sushi's
-- defaults so package updates can improve the defaults without rewriting your
-- ~/.config/hypr files.
require("hypr.monitors")
require("hypr.input")
require("hypr.bindings")
require("hypr.looknfeel")
require("hypr.autostart")

-- Toggle config flags dynamically.
require("default.hypr.toggles")

-- Add any other personal Hyprland configuration below.
-- o.window("qemu", { workspace = "5" })
