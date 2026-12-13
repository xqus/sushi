# Start making this machine's pacman keyring, which post-install/pacman.sh
# moves into place (install/helpers/pacman-keyring.sh).
source "$SUSHI_INSTALL/helpers/pacman-keyring.sh"
sushi_pacman_keyring_start
