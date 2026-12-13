echo "Enable speaker tuning for the Dell XPS 16 (DX16263, N1x)"

sku=$(cat /sys/class/dmi/id/product_sku 2>/dev/null || true)
if [[ ${sku,,} != "0d8e" ]]; then
  exit 0
fi

if [[ ! -r $SUSHI_PATH/default/audio/tunings/dell-xps-16-n1x/tuning.conf ]]; then
  echo "Waiting for sushi-settings to ship the dell-xps-16-n1x speaker tuning"
  exit 75
fi

sushi-pkg-add lsp-plugins-lv2

# An update from a TTY or SSH has no audio session yet, so keep this migration
# pending for the next graphical login without failing the update.
if ! pactl info >/dev/null 2>&1; then
  echo "Waiting for an audio session to apply speaker tuning"
  exit 75
fi

if ! sushi-audio-tuning on; then
  echo "Speaker tuning not applied yet. After logging in or rebooting, run: sushi audio tuning on" >&2
  exit 1
fi
