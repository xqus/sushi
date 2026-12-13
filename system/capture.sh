#!/bin/bash
# Capture the system files Omarchy's packages install (outside the desktop tree)
# into system/root/, rewriting Omarchy paths to the frozen copy.
# Usage: capture.sh [--dry-run]
set -euo pipefail
OUT="$(cd "$(dirname "$0")" && pwd)/root"
PKGS="omarchy omarchy-settings omarchy-boot omarchy-themes-intros omarchy-themes-backgrounds omarchy-themes-loops omarchy-power-profiles-daemon omarchy-screensaver omarchy-speedtest omarchy-hyprland-titlebars"
DROP='^/usr/share/omarchy/|^/usr/bin/omarchy|^/etc/skel/|^/usr/share/(doc|man|licenses)/|^/usr/share/pacman/|^/usr/share/libalpm/hooks/(00-omarchy-update-guard|05-omarchy-passwordless-revoke|10-omarchy-hyprland-reload-pause)|^/usr/share/libalpm/hooks/(90-omarchy-hyprland-reload-resume|91-omarchy-initcpio-rebuild)|^/usr/lib/(omarchy|power-profiles-daemon)|^/usr/bin/powerprofilesctl|^/usr/lib/systemd/user/omarchy|^/etc/sudoers.d/|^/usr/local/share/wayland-sessions|^/etc/profile.d/omarchy.sh|^/usr/share/uwsm/env.d/10-omarchy|^/etc/systemd/system/greetd.service.d/10-omarchy-wait-drm.conf|^/etc/pam.d/omarchy-login|^/etc/pam.d/greetd-greeter|^/etc/(pacman|os-release)|^/usr/share/plymouth/'
list=$(pacman -Qlq $PKGS | grep -v '/$' | sort -u | grep -vE "$DROP")
[ "${1:-}" = "--dry-run" ] && { echo "$list"; exit 0; }
while read -r f; do
  [ -f "$f" ] || continue
  mkdir -p "$OUT$(dirname "$f")"
  if file -b --mime "$f" | grep -q '^text/'; then
    sed -e 's#/usr/share/omarchy#/usr/local/share/desktop#g' -e 's#/usr/bin/omarchy#/usr/local/bin/omarchy#g' \
        -e 's#/usr/lib/omarchy-splash#/usr/lib/omarchy-splash#g' "$f" > "$OUT$f"; chmod --reference="$f" "$OUT$f"
  else cp -p "$f" "$OUT$f"; fi
done <<< "$list"
echo "captured $(find "$OUT" -type f | wc -l) files into $OUT"
# the boot-splash rebuild hook must not depend on the (removed) omarchy package
sed -i '/^Depends = omarchy$/d' "$OUT/usr/share/libalpm/hooks/90-omarchy-boot-splash.hook"
