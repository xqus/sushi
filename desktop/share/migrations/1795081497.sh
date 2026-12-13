echo "Keep the kernel's default free-memory watermark on GB10 machines"

# See install/hardware/gb10/memory-watermark.sh, which sets up new installs the same way.
sushi-hw-aarch64-gb10 || exit 0

sudo env PATH="$PATH" bash "$SUSHI_PATH/install/hardware/gb10/memory-watermark.sh"
sudo sysctl -p /etc/sysctl.d/zz-sushi-gb10-memory.conf >/dev/null || sushi-state set reboot-required
