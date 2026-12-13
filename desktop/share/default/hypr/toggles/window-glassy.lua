-- Frosted glass from the glassy Starship (#14726): whatever is behind a
-- see-through window or shell surface is blurred. sushi-theme-set-glass has
-- the terminals and GTK apps that must ask for that blur do so.
require("default.hypr.glass")()

-- Every window fades as a whole, since most apps draw their backgrounds solid.
-- GTK apps, such as Nautilus, get their blur from the backdrop-filter Glassy
-- adds to the user's gtk.css. Floating workspaces leave their opacity to this.
o.window(".*", { opacity = "0.75 0.75" })

hl.layer_rule({
  match = { namespace = "^(sushi-bar|sushi-menu|sushi-notifications|sushi-osd|sushi-polkit|sushi-reminders|sushi-clipboard|sushi-emojis|sushi-image-selector|sushi-keyboard-panel|sushi-network-qr)$" },
  blur = true,
  ignore_alpha = 0.3,
})
