echo "Show the disk unlock prompt on the ASUS Zenbook A14 (UX3407QA and UX3407RA)"

# See install/hardware/asus/fix-asus-zenbook-a14-boot.sh.
rebuild_marker="${SUSHI_LIMINE_REBUILD_MARKER:-/var/lib/sushi/migrations/1794765111}"

if ! sushi-hw-aarch64-qualcomm || ! { sushi-hw-match "UX3407QA" || sushi-hw-match "UX3407RA"; }; then
  exit 0
fi

sudo env PATH="$PATH" SUSHI_PATH="$SUSHI_PATH" bash -euo pipefail -c '
  source "$SUSHI_PATH/install/hardware/asus/fix-asus-zenbook-a14-boot.sh"
'

# A marker records the machine-wide rebuild: another user's run must not repeat
# it, while a missing marker still retries an interrupted rebuild.
if [[ ! -e $rebuild_marker ]]; then
  rebuild_log=$(mktemp)
  trap 'rm -f "$rebuild_log"' EXIT
  sudo limine-mkinitcpio 2>&1 | tee "$rebuild_log"

  # limine-mkinitcpio reports a kernel it could not rebuild and still exits 0.
  # That image lacks the display drivers, so the migration stays pending.
  if grep -q 'mkinitcpio failed for kernel' "$rebuild_log"; then
    echo "A boot image was not rebuilt. Fix the error above, then run sushi-migrate again before rebooting." >&2
    exit 1
  fi

  sudo install -Dm644 /dev/null "$rebuild_marker"
  sushi-state set reboot-required
fi
