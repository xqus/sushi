# The region's session environment, such as China's Node and npm mirrors
# (docs/regions.md).
environment="$SUSHI_PATH/default/regions/$(sushi-region)/environment.conf"
if [[ -f $environment ]]; then
  install -D -m 644 "$environment" /etc/environment.d/60-sushi-region.conf
else
  rm -f /etc/environment.d/60-sushi-region.conf
fi
