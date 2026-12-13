# Install OpenRazer on Razer laptops so the keyboard lighting follows the theme.

if sushi-hw-razer; then
  # --ask 4 lets pacman replace a hand-installed openrazer-driver-dkms, which conflicts.
  if sushi-pkg-present openrazer-driver-dkms; then
    pacman -S --noconfirm --needed --ask 4 linux-sushi-openrazer openrazer-driver
  else
    SUSHI_PKG_DEFER=1 sushi-pkg-add linux-sushi-openrazer openrazer-driver
  fi

  # Only the openrazer group may write the lighting controls. Create the system
  # group up front when openrazer-driver is deferred so usermod does not need a
  # separate post-flush queue; systemd-sysusers is a no-op once it exists.
  if [[ -n ${SUSHI_INSTALL_USER:-} ]]; then
    groupadd -rf openrazer
    usermod -aG openrazer "$SUSHI_INSTALL_USER"
  else
    mkdir -p /var/lib/sushi/provisioning
    grep -qxF openrazer /var/lib/sushi/provisioning/groups 2>/dev/null || echo openrazer >>/var/lib/sushi/provisioning/groups
  fi
fi
