echo "Generate themed shutdown icon for the current theme"

[[ ! -f /var/lib/sushi/login/shutdown.png ]] || exit 0

if [[ ! -x /usr/local/bin/sushi-theme-set-splash-colors || ! -x /usr/local/bin/sushi-theme-set-splash-icon ]]; then
  echo "Waiting for sushi update with sushi-theme-set-splash"
  exit 75
fi

sushi-theme-set-splash
