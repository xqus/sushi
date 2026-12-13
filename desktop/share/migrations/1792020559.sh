echo "Theme the Fcitx candidate window with the current Sushi theme"

# Activation selects the theme; the refresh then renders it, since the current
# theme was staged before its template existed.
sushi-theme-set-fcitx5 --activate
sushi-theme-refresh
