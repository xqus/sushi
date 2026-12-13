echo "Install OpenRazer on Razer laptops so the keyboard lighting follows the theme"

sushi-hw-razer && sushi-pkg-present linux-sushi || exit 0

# The modules only install next to the kernel they were built with.
installed=$(pacman -Q linux-sushi | cut -d' ' -f2)
offered=$(pacman -Si linux-sushi-openrazer 2>/dev/null | grep -o 'linux-sushi=[^ ]*' || true)

if [[ $offered != "linux-sushi=$installed" ]] || ! pacman -Si openrazer-driver &>/dev/null; then
  echo "Waiting for linux-sushi-openrazer $installed to reach this machine's packages"
  exit 75
fi

sudo env PATH="$PATH" SUSHI_PATH="$SUSHI_PATH" SUSHI_INSTALL_USER="$USER" bash -euo pipefail -c '
  source "$SUSHI_PATH/install/hardware/razer.sh"
'

# Only lands now if this session already holds the group; otherwise at the first theme change after a reboot.
sushi-theme-set-keyboard-razer
