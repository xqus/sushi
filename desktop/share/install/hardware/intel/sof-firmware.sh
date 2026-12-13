# Install Sound Open Firmware for Intel audio DSPs. The sof-audio-pci-intel-*
# driver family requires this firmware; without it PipeWire exposes only a
# Dummy Output sink.

if sushi-hw-intel-sof; then
  SUSHI_PKG_DEFER=1 sushi-pkg-add sof-firmware
fi
