#!/bin/bash
# sushi installer: put the frozen desktop, system files and user config in place.
# Idempotent. DRY=1 ./install.sh  shows what would change without touching anything.
# Needs: sudo, rsync, and the packages in packages.txt (see PACKAGES below).
set -euo pipefail
cd "$(dirname "$0")"
# -rlpt, not -a: never copy the repo checkout's owner/group onto the system.
RS=(rsync -rlpt --itemize-changes); [ -n "${DRY:-}" ] && RS+=(--dry-run)
run() { echo "+ $*"; "$@"; }

# 1. Frozen desktop tree and commands.
run sudo "${RS[@]}" desktop/share/ /usr/local/share/desktop/
run sudo "${RS[@]}" desktop/bin/ /usr/local/bin/

# 1b. Compatibility layer: installed third-party apps (aether, voxtype, owe, ...) still call
#     omarchy-* commands, read OMARCHY_PATH and ~/.config|.local/state|.cache/omarchy.  # rename:keep
#     compat/commands.txt lists the commands; docs/compat.md says which app needs what.  # rename:keep
[ -n "${DRY:-}" ] || run sudo compat/install-compat.sh system

# 2. System files: captured layer, then hand-made overlay (wins on conflict).
run sudo "${RS[@]}" system/root/ /
run sudo "${RS[@]}" system/overlay/ /
run sudo bash -c 'chown root:root / /usr 2>/dev/null; chmod 0440 /etc/sudoers.d/desktop-* && chmod 0755 /etc/sudoers.d'

# 3. User config. ~/.bashrc is kept apart from ~/.config.
run "${RS[@]}" --exclude=bashrc config/ "$HOME/.config/"
if [ -z "${DRY:-}" ]; then
  [ -e "$HOME/.bashrc" ] && cp -n "$HOME/.bashrc" "$HOME/.bashrc.pre-sushi"
  cp config/bashrc "$HOME/.bashrc"
fi

# 3b. Claude Code mods (local marketplace read in place; no-op without the claude CLI).
if [ -z "${DRY:-}" ] && command -v claude >/dev/null; then
  claude plugin marketplace add "$PWD/config/claude/mods" >/dev/null 2>&1 || true
  claude plugin install subagent-sidebar@sushi-mods >/dev/null 2>&1 || true
fi

# 3c. Old-name links for the user directories (~/.config/omarchy -> sushi etc., see docs/compat.md).  # rename:keep
[ -n "${DRY:-}" ] || run compat/install-compat.sh user

# 4. Packages (skips the removed upstream packages and anything not in the repos, e.g. AUR).
if [ -z "${DRY:-}" ] && [ "${PACKAGES:-1}" = 1 ]; then
  grep -vE '^(omarchy|linux-omarchy|systemd-boot-omarchy)' packages.txt | sort -u > /tmp/sushi-pkgs  # rename:keep (upstream package names)
  pacman -Slq | sort -u | comm -12 - /tmp/sushi-pkgs | sudo pacman -S --needed -
  echo "Not in the repos (install by hand / from AUR):"; pacman -Slq | sort -u | comm -13 - /tmp/sushi-pkgs
fi

# 5. Activate.
if [ -z "${DRY:-}" ]; then
  sudo fc-cache -f /usr/local/share/fonts
  sudo plymouth-set-default-theme sushi
  sudo systemctl daemon-reload; systemctl --user daemon-reload
  sudo limine-update   # rebuild boot images with the splash
fi
# 6. Optional: system-wide DNS filter (AdGuard Home + unbound). Off by default; opt in with DNS_FILTER=1.
if [ -z "${DRY:-}" ] && [ "${DNS_FILTER:-0}" = 1 ]; then
  system/dns-filter/bin/sushi-dns-install
fi
echo "done${DRY:+ (dry run)}"
