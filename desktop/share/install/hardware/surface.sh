# The Marvell Wi-Fi firmware is for x86 Surfaces only; Snapdragon Surfaces use Qualcomm Wi-Fi.
if sushi-hw-surface && sushi-hw-x86; then
  SUSHI_PKG_DEFER=1 sushi-pkg-add linux-firmware-marvell
fi
