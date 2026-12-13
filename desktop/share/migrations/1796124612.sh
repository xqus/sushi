echo "Draw icon-set icons for local models and desktop AI apps"

# Earlier runs of sushi-models-launchers wrote regular fallback SVGs straight
# into the user's hicolor icon directory, which kept sushi-theme-set-icons
# from linking the active icon set's themed icons over them. Clear only the
# dark tiles sushi-models-launchers generated, leaving any user-drawn SVG.
icons_dir="${XDG_DATA_HOME:-$HOME/.local/share}/icons/hicolor/scalable/apps"
shopt -s nullglob
for icon in "$icons_dir"/sushi-models-*.svg; do
  [[ -f $icon && ! -L $icon ]] || continue
  if grep -q '<rect x="32" y="32" width="448" height="448" rx="104" fill="#16161e"' "$icon"; then
    rm -f "$icon"
  fi
done

# Render the new local-model and desktop AI app icons right away, then refresh
# any existing local-model launchers so they pick up X-Sushi-Titlebar-Icon
# and seed fallback tiles for the Original icon set.
sushi-theme-set-icons || true
launchers=("${XDG_DATA_HOME:-$HOME/.local/share}/applications"/sushi-models-*.desktop)
if (( ${#launchers[@]} > 0 )); then
  sushi-models-launchers || true
fi
