# Toasts stack newest-on-top, so the theme invitation goes first to sit below
# the keybindings one.
sushi-notification-send -u critical -g 󰸌 "$(sushi-i18n firstRun.themeTitle)" \
  "$(sushi-i18n firstRun.themeBody)" \
  --exec sushi-shell shell summon sushi.image-picker '{"source":"themes"}'

# The catalog entry holds a real newline, not a literal \n: the card renders the
# body as it arrives, and elides past three lines.
sushi-notification-send -u critical -g  "$(sushi-i18n firstRun.keybindingsTitle)" \
  "$(sushi-i18n firstRun.keybindingsBody)" \
  --exec sushi-menu-keybindings
