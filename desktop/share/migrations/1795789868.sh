echo "Enable Panel Self Refresh on the Anduril BlueChip"

# See install/hardware/anduril/fix-anduril-bluechip-boot.sh. Adds
# msm.psr_enabled=1 to the bluechip boot drop-in and rebuilds the boot image
# once per machine.
rebuild_marker="${SUSHI_LIMINE_REBUILD_MARKER:-/var/lib/sushi/migrations/1795789868}"

if ! sushi-hw-aarch64-qualcomm || ! sushi-hw-match-device-tree anduril,bluechip; then
  exit 0
fi

sudo env PATH="$PATH" SUSHI_PATH="$SUSHI_PATH" bash -euo pipefail -c '
  source "$SUSHI_PATH/install/hardware/anduril/fix-anduril-bluechip-boot.sh"
'

if [[ ! -e $rebuild_marker ]]; then
  if ! sudo sushi-boot-rebuild; then
    echo "A boot image was not rebuilt. Fix the error above, then run sushi-migrate again before rebooting." >&2
    exit 1
  fi

  sudo install -Dm644 /dev/null "$rebuild_marker"
  sushi-state set reboot-required
fi
