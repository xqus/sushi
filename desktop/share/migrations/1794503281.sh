echo "Give Snapdragon power profiles a CPU frequency floor for bursty work"

# See bin/sushi-powerprofiles-floor. Another user's run has already enabled
# the service, so it is only started.
if ! sushi-hw-aarch64-qualcomm; then
  exit 0
fi

if [[ ! -e /etc/systemd/system/sushi-powerprofiles-floor.service ]]; then
  sudo env PATH="$PATH" SUSHI_PATH="$SUSHI_PATH" bash -euo pipefail -c '
    source "$SUSHI_PATH/install/hardware/qualcomm/powerprofiles-floor.sh"
  '
fi

sudo systemctl start sushi-powerprofiles-floor.service
