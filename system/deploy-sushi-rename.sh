#!/bin/bash
# One-shot live deployment of the omarchy -> sushi rename (repo commit range
# BASE..HEAD of branch sushi-rename). Run ONCE, as root, after the repo checks pass:
#
#   sudo system/deploy-sushi-rename.sh <repo-dir> <base-rev> [--no-boot]
#
# Rollback point first (not done here): snapper -c root/home create "pre-sushi-rename"
# and the tar of /etc/... in ~/de-omarchy-backup-2026-12-13/pre-sushi-rename/.
#
# What it does, in this order:
#   0  records the enabled units (system + user) and refuses to run without a backup
#   1  rsync -rlpt --chown=root:root of desktop/share, desktop/bin, system/root, system/overlay
#      (NEVER -a: on 2026-12-13 `rsync -a` copied uid 1000 onto / and /usr and broke sudo);
#      sudoers.d 0440 / dir 0755; `visudo -c` must pass before anything is removed
#   2  removes the OLD-named files (git diff --name-status -M BASE..HEAD, only files that are
#      not part of the new tree), plus dangling enable links with the old name
#   3  live-only files (not in the repo): moves/renames them with the same mapping,
#      renames the passwordless-sudo grant atomically and re-arms its expiry timer
#   4  compat layer (compat/install-compat.sh system), /var/lib/omarchy -> sushi
#   5  systemd: daemon-reload, same enablement for the new names (system and user)
#   6  user files: ~/.config|.local/state|.cache dirs moved, old-name links, own files
#      rewritten with branding/rename-omarchy.py --tree
#   7  limine-update (unless --no-boot) and a log of what it said
#   8  sanity: visudo -c, no uid-1000 files under /etc /usr, hook/tmpfiles text,
#      greetd and pam targets
set -euo pipefail
[ "$(id -u)" = 0 ] || { echo "run as root" >&2; exit 1; }
REPO=$(cd "${1:?repo dir}" && pwd); BASE=${2:?base rev}; NOBOOT=${3:-}
U=${SUDO_USER:-xqus}; UID_=$(id -u "$U"); UHOME=$(getent passwd "$U" | cut -d: -f6)
BK=$UHOME/de-omarchy-backup-2026-12-13/pre-sushi-rename
LOG=$BK/deploy.log
RENAME=$REPO/branding/rename-omarchy.py
[ -s "$BK/pre-sushi-rename.tar.gz" ] || { echo "no backup tar in $BK, stop" >&2; exit 1; }
mkdir -p "$BK/plan"; exec > >(tee -a "$LOG") 2>&1
echo "=== deploy-sushi-rename $(date -Is) repo=$REPO base=$BASE user=$U"

as_user() { runuser -u "$U" -- env HOME="$UHOME" XDG_RUNTIME_DIR="/run/user/$UID_" \
              DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$UID_/bus" "$@"; }
map() { python3 -I -c 'import sys,importlib.util as u
s=u.spec_from_file_location("r",sys.argv[1]);m=u.module_from_spec(s);s.loader.exec_module(m)
print(m.map_name(sys.argv[2]))' "$RENAME" "$1"; }
rewrite() { python3 -I "$RENAME" --tree "$@"; }

# ---- 0. before-state ---------------------------------------------------------
systemctl list-unit-files --state=enabled --no-legend | awk '{print $1}' | sort > "$BK/enabled-system.before"
as_user systemctl --user list-unit-files --state=enabled --no-legend | awk '{print $1}' | sort > "$BK/enabled-user.before"

# ---- 1. rsync new files -------------------------------------------------------
RS=(rsync -rlpt --chown=root:root --chmod=Dgo-w,Fgo-w --itemize-changes)
"${RS[@]}" "$REPO/desktop/share/" /usr/local/share/desktop/ | tail -n 3
"${RS[@]}" "$REPO/desktop/bin/" /usr/local/bin/ | tail -n 3
"${RS[@]}" "$REPO/system/root/" / | tail -n 3
"${RS[@]}" "$REPO/system/overlay/" / | tail -n 3
chown root:root / /usr /etc /usr/local /usr/local/bin /usr/local/share /usr/local/share/desktop
chmod 0755 /etc/sudoers.d; chown root:root /etc/sudoers.d
chmod 0440 /etc/sudoers.d/desktop-*
visudo -c

# ---- 2. old-named files -------------------------------------------------------
python3 -I - "$REPO" "$BASE" "$BK/plan" <<'PY'
import os, subprocess, sys
repo, base, out = sys.argv[1:4]
def abspath(p):
    for pre, dst in (('system/root/', '/'), ('system/overlay/', '/'),
                     ('desktop/bin/', '/usr/local/bin/'), ('desktop/share/', '/usr/local/share/desktop/')):
        if p.startswith(pre): return dst + p[len(pre):]
raw = subprocess.check_output(['git', '-c', 'safe.directory=*', '-c', 'diff.renameLimit=5000', '-C', repo, 'diff', '--name-status', '-M', '-z',
                               base + '..HEAD', '--', 'system/root', 'system/overlay', 'desktop/bin', 'desktop/share']).split(b'\0')
new = {abspath(p) for p in subprocess.check_output(['git', '-c', 'safe.directory=*', '-C', repo, 'ls-files', '-z']).decode().split('\0') if p and abspath(p)}
old = []; i = 0
while i < len(raw) - 1:
    st = raw[i].decode()
    if st[0] == 'R': old.append(raw[i + 1].decode()); i += 3
    elif st[0] == 'D': old.append(raw[i + 1].decode()); i += 2
    else: i += 2 if st[0] != 'C' else 3
paths = sorted({abspath(p) for p in old} - new - {None})
open(out + '/old-paths.txt', 'w').write('\n'.join(paths) + '\n')
print('old-named paths to remove:', len(paths))
PY
n=0; while IFS= read -r p; do
  case "$p" in /etc/*|/usr/*) ;; *) echo "refusing odd path $p" >&2; exit 1;; esac
  if [ -e "$p" ] || [ -L "$p" ]; then rm -f -- "$p"; n=$((n+1)); fi
done < "$BK/plan/old-paths.txt"
echo "removed $n old files"
# emptied directories that carry the old name (anything left holds files the repo never had: listed)
find /usr/local/share/desktop /usr/local/lib /etc /usr/share /usr/lib /var/lib -xdev -depth -type d -iname '*omarchy*' -empty -delete 2>/dev/null || true
find /usr/local/share/desktop /usr/local/lib /etc /usr/share /usr/lib -xdev -iname '*omarchy*' 2>/dev/null \
  | grep -v '^/usr/share/voxtype/' > "$BK/plan/left-after-delete.txt" || true
echo "old-named paths still present (reviewed below): $(wc -l < "$BK/plan/left-after-delete.txt")"

# ---- 3. live-only files (never in the repo) -----------------------------------
# 3a passwordless-sudo grant: new name first, then the old one, so sudo never loses it
old_grant=$(ls /etc/sudoers.d/99-omarchy-nopasswd-* 2>/dev/null || true)
for g in $old_grant; do
  ng=/etc/sudoers.d/$(map "${g##*/}")
  install -m 0440 -o root -g root "$g" "$ng"; visudo -c -f "$ng"; rm -f "$g"
done
# its expiry timer (transient, old name): same deadline under the new name
for t in $(systemctl list-units --all --no-legend 'omarchy-nopasswd-expire-*.timer' | awk '{print $1}'); do
  at=$(systemctl show "$t" -p TimersCalendar --value | sed -n 's/.*OnCalendar=\(.*\) ; next_elapse.*/\1/p')
  nt=$(map "${t%.timer}")
  if [ -n "$at" ]; then
    systemd-run --quiet --collect --on-calendar="$at" --timer-property=AccuracySec=1s --unit="$nt" \
      -- /usr/local/bin/sushi-sudo-passwordless __expire "$(echo "$nt" | cut -d- -f4)"
    systemctl stop "$t" "${t%.timer}.service" || true
    echo "expiry timer $t -> $nt.timer ($at)"
  fi
done
# 3b state directory, with the old name left as a link by the compat step
if [ -d /var/lib/omarchy ] && [ ! -L /var/lib/omarchy ]; then
  if [ -e /var/lib/sushi ]; then echo "/var/lib/sushi exists, not merging" >&2; exit 1; fi
  mv /var/lib/omarchy /var/lib/sushi
fi
# 3c small live-only files: same mapping, content and name
mkdir -p "$BK/stale"
[ -e /etc/greetd/config.toml.omarchy ] && mv /etc/greetd/config.toml.omarchy "$BK/stale/"
for f in /etc/sddm.conf.d/99-omarchy-login.conf /etc/sddm.conf.d/autologin.conf /etc/default/limine \
         /etc/snapper/configs/root /usr/share/pixmaps/omarchy.png /usr/local/lib/desktop/screensaver/omarchy-screensaver; do
  [ -e "$f" ] || continue
  [ -f "$BK/stale-$(basename "$f")" ] || cp -p "$f" "$BK/stale-$(basename "$f")" 2>/dev/null || true
  rewrite "$f" >/dev/null
done
chown root:root /usr/local/lib/desktop/screensaver/* 2>/dev/null || true

# 3d leftovers of the old name that no repo file accounts for: superseded by a new-name file
# (removed), or renamed with the same mapping. Empty directories go.
find /usr/local/share/desktop /usr/local/lib /etc /usr/share /usr/lib -xdev -iname '*omarchy*' 2>/dev/null \
  | grep -v '^/usr/share/voxtype/' | sort -r > "$BK/plan/left-after-delete.txt" || true
while IFS= read -r p; do
  [ -e "$p" ] || [ -L "$p" ] || continue
  if [ -d "$p" ] && [ ! -L "$p" ]; then find "$p" -depth -empty -delete 2>/dev/null || true; continue; fi
  n=$(dirname "$p")/$(map "$(basename "$p")")
  if [ -e "$n" ] || [ -L "$n" ]; then rm -f -- "$p"; else rewrite "$p" >/dev/null; fi
done < "$BK/plan/left-after-delete.txt"
find /usr/local/share/desktop /etc /usr/share /usr/lib -xdev -iname '*omarchy*' 2>/dev/null | grep -v '^/usr/share/voxtype/' \
  > "$BK/plan/left-final.txt" || true
echo "old-named paths left after 3d: $(wc -l < "$BK/plan/left-final.txt")"

# ---- 4. compat layer (system) -------------------------------------------------
"$REPO/compat/install-compat.sh" system
fc-cache -f /usr/share/fonts/sushi /usr/local/share/fonts 2>/dev/null || fc-cache -f

# ---- 5. systemd (system) ------------------------------------------------------
find /etc/systemd /usr/lib/systemd -xtype l -iname '*omarchy*' -delete 2>/dev/null || true
systemctl daemon-reload
while read -r u; do
  case "$u" in *omarchy*) n=$(map "$u");; *) continue;; esac
  if [ -e "/etc/systemd/system/$n" ] || [ -e "/usr/lib/systemd/system/$n" ] || [ -e "/usr/local/share/desktop/default/systemd/system/$n" ]; then
    systemctl is-enabled --quiet "$n" 2>/dev/null || systemctl enable "$n" || echo "WARN could not enable $n"
  fi
done < "$BK/enabled-system.before"

# ---- 6. user files ------------------------------------------------------------
as_user systemctl --user set-environment SUSHI_PATH=/usr/local/share/desktop
as_user dbus-update-activation-environment SUSHI_PATH=/usr/local/share/desktop 2>/dev/null || true
mvdir() {  # a new-name dir already created by a script that ran meanwhile is merged in (old files win)
  [ -d "$1" ] && [ ! -L "$1" ] || return 0
  if [ -e "$2" ]; then as_user cp -an "$2/." "$1/" && as_user rm -rf "$2"; fi
  as_user mv "$1" "$2"
}
mvdir "$UHOME/.config/omarchy" "$UHOME/.config/sushi"
mvdir "$UHOME/.local/state/omarchy" "$UHOME/.local/state/sushi"
mvdir "$UHOME/.cache/omarchy" "$UHOME/.cache/sushi"
# own config: names and contents. NOT touched: nvim, browser profiles, voxtype (its own config),
# cliamp/history.toml and ~/.local/state/Sushi (omasnap's own state), clipboard history.
cfg=$UHOME/.config
as_user python3 -I "$RENAME" --tree "$cfg/sushi" "$cfg/alacritty" "$cfg/fcitx5" "$cfg/foot" "$cfg/ghostty" \
  "$cfg/herdr" "$cfg/hypr" "$cfg/hyprland-mimeapps.list" "$cfg/hyprland-preview-share-picker" "$cfg/kitty" \
  "$cfg/mimeapps.list" "$cfg/tmux" "$cfg/qtengine" "$cfg/cliamp/config.toml" "$cfg/systemd" \
  "$UHOME/.local/share/applications" "$UHOME/.bashrc"
# state: generated wrappers/themes are rewritten (agent-accounts/bin/claude called omarchy-agent-account-exec),
# user data (clipboard, notifications, protondrive state, migration markers) only gets new names
as_user python3 -I "$RENAME" --tree "$UHOME/.local/state/sushi" --exclude clipboard-images --exclude notifications \
  --exclude protondrive-sync --exclude migrations --exclude done --exclude clipboard-history.json
as_user python3 -I "$RENAME" --names-only --tree "$UHOME/.local/share/fcitx5/themes"
# stale untracked copy of units next to the tree
python3 -I "$RENAME" --tree /usr/local/share/desktop-extra; chown -R root:root /usr/local/share/desktop-extra
# browser native-messaging hosts: new com.sushi.* next to the old com.omarchy.* names (installed extensions may
# still ask for com.omarchy.*), both pointing at the renamed host scripts
for f in "$cfg"/*/NativeMessagingHosts/com.omarchy.*.json "$cfg"/BraveSoftware/*/NativeMessagingHosts/com.omarchy.*.json; do
  [ -f "$f" ] || continue
  d=$(dirname "$f"); b=$(basename "$f")
  as_user python3 -I - "$RENAME" "$f" "$d/$(map "$b")" <<'PY'
import sys, importlib.util as u
s = u.spec_from_file_location('r', sys.argv[1]); m = u.module_from_spec(s); s.loader.exec_module(m)
raw = open(sys.argv[2], 'rb').read()
open(sys.argv[3], 'wb').write(m.map_bytes(raw))
open(sys.argv[2], 'wb').write(raw.replace(b'/bin/omarchy-', b'/bin/sushi-'))
PY
done
as_user "$REPO/compat/install-compat.sh" user
as_user update-desktop-database "$UHOME/.local/share/applications" 2>/dev/null || true

# ---- 5b. systemd (user): same enablement for the new names ---------------------
as_user systemctl --user daemon-reload
as_user systemctl --user list-units --all --plain --no-legend 'omarchy-*' | awk '{print $1, $3}' | sort > "$BK/plan/user-old-units.txt" || true
while read -r u act; do
  case "$u" in omarchy-browser-*) continue;; esac   # transient app scope of the running browser: untouched
  n=$(map "$u")
  as_user systemctl --user is-enabled --quiet "$n" 2>/dev/null || { grep -qx "$u" "$BK/enabled-user.before" && as_user systemctl --user enable "$n" || true; }
  if [ "$act" = active ]; then as_user systemctl --user stop "$u" || true; as_user systemctl --user start "$n" || echo "WARN could not start $n"; fi
done < "$BK/plan/user-old-units.txt"

# ---- 7. boot images -----------------------------------------------------------
if [ "$NOBOOT" != --no-boot ]; then
  limine-update 2>&1 | tee "$BK/limine-update.log" | tail -n 25
fi

# ---- 8. sanity ---------------------------------------------------------------
visudo -c
bad=$(find /etc /usr -xdev -uid 1000 2>/dev/null | head -n 20); [ -z "$bad" ] || { echo "uid 1000 files:"; echo "$bad"; }
python3 - <<'PY'
import re
s = open('/usr/local/bin/sushi-sudo-passwordless').read()
hook = re.search(r"\[\[ \$hook == '(.*?)' \]\]", s, re.S).group(1)
live = open('/usr/share/libalpm/hooks/05-sushi-passwordless-revoke.hook').read().rstrip('\n')
print('passwordless hook text matches script:', hook == live)
PY
grep -vE '^\s*(#|$)' /etc/tmpfiles.d/sushi-nopasswd-sudo.conf
echo "=== done $(date -Is)"
