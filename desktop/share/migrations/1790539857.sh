echo "Install Monologue, the webcam recorder"

if [[ ! -f $HOME/.local/state/sushi/preinstalls-removed ]]; then
  sushi-pkg-add monologue
fi
