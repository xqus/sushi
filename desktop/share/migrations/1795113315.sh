echo "Restage the current theme so it picks up its packaged background loops"

# 1795093470 installed sushi-themes-loops, but the current theme is a copy
# staged by sushi-theme-set, so its loops only arrive with the next theme
# switch. Refreshing restages it without playing an intro.
theme=$(cat "$HOME/.local/state/sushi/current/theme.name" 2>/dev/null || true)
staged_backgrounds="$HOME/.local/state/sushi/current/theme/backgrounds"
if [[ -n $theme && -d /usr/local/share/desktop/themes/$theme/backgrounds/loops && -d $staged_backgrounds && ! -d $staged_backgrounds/loops ]]; then
  sushi-theme-refresh
fi
