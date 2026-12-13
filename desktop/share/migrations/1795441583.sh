echo "Pre-generate shutdown-ramfs after boot for faster shutdown"

# New installs enable this in install/config/enable-services.sh. Existing
# installs wait until sushi-settings delivers the timer unit.
if [[ ! -f /etc/systemd/system/sushi-shutdown-ramfs.timer ]]; then
  echo "Waiting for the sushi-settings package that ships sushi-shutdown-ramfs.timer" >&2
  exit 75
fi

as_root() {
  if (( EUID == 0 )); then
    "$@"
  else
    sudo "$@"
  fi
}

if ! systemctl is-enabled --quiet sushi-shutdown-ramfs.timer 2>/dev/null; then
  if ! as_root systemctl enable --now sushi-shutdown-ramfs.timer; then
    echo "Could not enable sushi-shutdown-ramfs.timer; shutdown-ramfs will keep generating during shutdown." >&2
    exit 1
  fi
fi
