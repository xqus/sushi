#!/usr/bin/env bash
# Read-only: warn when the installed Qt (qt6-declarative major.minor) differs from the one the
# installed quickshell was built against, i.e. when quickshell needs a local rebuild.
# Exit 0 = fine, 1 = rebuild advised, 2 = cannot tell.
set -u
qt_now=$(pacman -Q qt6-declarative 2>/dev/null | awk '{print $2}')
[ -n "$qt_now" ] || { echo "qt6-declarative not installed" >&2; exit 2; }
# The highest Qt_6.N symbol version the binary links against = the Qt minor it was built with.
built=$(objdump -p /usr/bin/quickshell 2>/dev/null | grep -oE 'Qt_6\.[0-9]+' | sed 's/^Qt_//' | sort -uV | tail -1)
[ -n "$built" ] || { echo "cannot determine the Qt quickshell was built against" >&2; exit 2; }
mm() { echo "$1" | cut -d- -f1 | cut -d. -f1,2; }
if [ "$(mm "$qt_now")" != "$(mm "$built")" ]; then
  echo "quickshell was built against Qt $built, installed qt6-declarative is $qt_now: rebuild it:"
  echo "  cd ~/code/sushi/pkgbuilds/quickshell && makepkg -sCf   (then sudo pacman -U, sushi-restart-shell)"
  exit 1
fi
echo "quickshell matches Qt $(mm "$qt_now") (built against $built, installed $qt_now)"
