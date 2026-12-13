#!/bin/bash
# Compatibility layer for installed third-party apps whose binaries have
# "omarchy" names compiled in (see docs/compat.md). Idempotent.
#   compat/install-compat.sh system   as root: commands, tree links, /usr/share/omarchy,
#                                     compat .desktop, /var/lib/omarchy
#   compat/install-compat.sh user     as the user: ~/.config|.local/state|.cache old-name links
# It never replaces a real directory or file; it only adds/refreshes links.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
tree=/usr/local/share/desktop

link_dir() {  # link_dir <old-name> <new-name>: old -> new, only when new exists and old is free
  local old=$1 new=$2
  [ -d "$new" ] || return 0
  if [ -L "$old" ]; then ln -sfn "$(basename "$new")" "$old"
  elif [ -e "$old" ]; then echo "compat: $old is a real path, left alone" >&2
  else ln -s "$(basename "$new")" "$old"; fi
}

case "${1:-}" in
system)
  [ "$(id -u)" = 0 ] || { echo "run as root" >&2; exit 1; }
  grep -vE '^\s*(#|$)' "$here/commands.txt" | while read -r c; do
    if [ -f "$here/bin/omarchy-$c" ]; then install -m 0755 -o root -g root "$here/bin/omarchy-$c" "/usr/local/bin/omarchy-$c"
    else ln -sfn "sushi-$c" "/usr/local/bin/omarchy-$c"; fi
    ln -sfn "/usr/local/bin/omarchy-$c" "$tree/bin/omarchy-$c"
  done
  ln -sfn "$tree" /usr/share/omarchy
  mkdir -p /usr/local/share/applications
  install -m 0644 -o root -g root "$here"/applications/*.desktop /usr/local/share/applications/
  link_dir /var/lib/omarchy /var/lib/sushi
  ;;
user)
  [ "$(id -u)" != 0 ] || { echo "run as the user, not root" >&2; exit 1; }
  link_dir "$HOME/.config/omarchy" "$HOME/.config/sushi"
  link_dir "$HOME/.local/state/omarchy" "$HOME/.local/state/sushi"
  link_dir "$HOME/.cache/omarchy" "$HOME/.cache/sushi"
  ;;
*) echo "usage: $0 system|user" >&2; exit 2 ;;
esac
