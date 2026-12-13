# Finish pacman after package installation completes. Sushi ships no pacman.conf
# or mirrorlist of its own: the machine keeps Arch's. A Mac's image brings
# its keyrings, as the ISO does on x86; every other aarch64 platform installs
# Arch Linux ARM's before its repositories replace the offline ones, and trust
# every installed keyring before the first signed sync.
source "$SUSHI_PATH/install/helpers/pacman-keyring.sh"
source "$SUSHI_PATH/install/helpers/image-target.sh"
platform=$(sushi-hw-platform)
alarm_keyring=0
if [[ $platform == aarch64* && $platform != "aarch64-apple" ]]; then
  alarm_keyring=1
fi

if (( alarm_keyring )); then
  sushi-pkg-add archlinuxarm-keyring
fi

# An image build leaves the keyring to each machine's first boot, so no two
# share a master key (install/helpers/image-target.sh). An install's keyring
# was started at the beginning of system setup (config/pacman-keyring.sh) and
# lands here, or is made here when it wasn't.
if (( alarm_keyring )); then
  if sushi_image_init && sushi_image_manifest_present; then
    install -m 0644 /dev/null "$sushi_image_keyring_request"
  else
    sushi_pacman_keyring_finish
  fi
fi

# Wait for CUPS to own the file, the way sushi-settings does, so pacman does
# not turn the override into a .pacnew during ISO package installation.
if [[ -f $SUSHI_PATH/etc-overrides/cups-cups-files.conf && -f /etc/cups/cups-files.conf ]]; then
  install -m 0640 -o root -g cups "$SUSHI_PATH/etc-overrides/cups-cups-files.conf" /etc/cups/cups-files.conf
  rm -f /etc/cups/cups-files.conf.pacnew
fi
