echo "Add Terminal and Browser to the app launcher"

# Only these two, so apps the user removed from the launcher stay removed.
mkdir -p ~/.local/share/applications
cp "$SUSHI_PATH/applications/sushi-terminal.desktop" "$SUSHI_PATH/applications/sushi-browser.desktop" ~/.local/share/applications/
update-desktop-database ~/.local/share/applications
sushi-theme-set-icons || true
