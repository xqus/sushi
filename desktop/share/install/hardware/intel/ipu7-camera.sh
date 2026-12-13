# Install MIPI camera support for Intel IPU7 hardware

if grep -q "OVTI08F4" /sys/bus/acpi/devices/*/hid 2>/dev/null; then
  _ipu7_sole_linux_sushi() {
    local found=0 pkgbase
    sushi-hw-x86 && sushi-pkg-present linux-sushi || return 1
    for pkgbase in /usr/lib/modules/*/pkgbase; do
      [[ -f $pkgbase ]] || continue
      [[ $(<"$pkgbase") == "linux-sushi" ]] || return 1
      found=1
    done
    (( found ))
  }

  if _ipu7_sole_linux_sushi; then
    ipu7_pkg=linux-sushi-ipu7
    v4l2_pkg=linux-sushi-v4l2loopback
    sushi-pkg-present intel-ipu7-drivers-dkms && ipu7_pkg=intel-ipu7-drivers-dkms
    sushi-pkg-present v4l2loopback-dkms && v4l2_pkg=v4l2loopback-dkms
  else
    ipu7_pkg=intel-ipu7-drivers-dkms
    v4l2_pkg=v4l2loopback-dkms
  fi

  SUSHI_PKG_DEFER=1 sushi-pkg-add "$ipu7_pkg" "$v4l2_pkg" intel-ipu7-camera

  if [[ -z ${SUSHI_INSTALL_USER:-} ]]; then
    mkdir -p /var/lib/sushi/provisioning
    grep -qxF video /var/lib/sushi/provisioning/groups 2>/dev/null || echo video >>/var/lib/sushi/provisioning/groups
  fi
fi
