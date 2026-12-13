echo "Quiet the efivarfs mount error Snapdragon laptops print at boot"

# See install/hardware/qualcomm/initramfs.sh. The boot image picks the hook up
# the next time it is rebuilt, which every kernel update does; the message is
# harmless until then, so this does not rebuild it now.
if ! sushi-hw-aarch64-qualcomm; then
  exit 0
fi

# Another user's run already wrote it.
if [[ -f /etc/initcpio/install/sushi-quiet-efivars ]] &&
  grep -Fqx "HOOKS+=(sushi-quiet-efivars)" /etc/mkinitcpio.conf.d/qualcomm-platform.conf 2>/dev/null; then
  exit 0
fi

sudo env PATH="$PATH" SUSHI_PATH="$SUSHI_PATH" bash -euo pipefail -c '
  source "$SUSHI_PATH/install/hardware/qualcomm/initramfs.sh"
'
