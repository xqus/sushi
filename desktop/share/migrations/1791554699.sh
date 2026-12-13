echo "Switch to Sushi's power-profiles-daemon build with CPPC support for ARM laptops"

# Stock power-profiles-daemon has no driver for cppc_cpufreq, so ARM laptops
# only get placeholder profiles that change nothing. pacman -Q also answers for
# the provided name, so check for the Sushi build itself.
if sushi-pkg-present power-profiles-daemon && sushi-pkg-missing sushi-power-profiles-daemon; then
  # One transaction with --ask 4 so pacman accepts replacing the conflicting
  # power-profiles-daemon in place; dependents stay satisfied through the
  # provides.
  sudo pacman -S --noconfirm --ask 4 sushi-power-profiles-daemon

  # The running daemon keeps the old binary until restarted, and only the new
  # one offers a performance profile, so reapply the AC/battery choice after.
  # Leave a daemon the user stopped or masked alone: setting a profile would
  # start it through D-Bus activation, or fail when it is masked.
  if systemctl is-active --quiet power-profiles-daemon.service; then
    sudo systemctl try-restart power-profiles-daemon.service
    # Switching needs polkit's active-session grant, which an update over SSH
    # lacks; sushi-powerprofiles-init applies it at the next login instead.
    sushi-powerprofiles-set autodetect || echo "The power profile will be applied at the next login"
  fi
fi
