echo "Install Fantasi, the image maker"

if [[ ! -f $HOME/.local/state/sushi/preinstalls-removed ]]; then
  sushi-pkg-add fantasi
fi
