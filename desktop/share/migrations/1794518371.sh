echo "Install xrandr so Wine tray menus open at the pointer"

# sushi-tray-context-menu reads Xwayland's monitor layout with xrandr to
# place a Wine app's own tray menu where it was right-clicked.
sushi-pkg-add xorg-xrandr
