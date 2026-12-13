echo "Install basecamp (basecamp-cli) via mise wrapper"

if [[ ! -f $HOME/.local/state/sushi/preinstalls-removed ]]; then
  sushi-mise-install github:basecamp/basecamp-cli basecamp
fi
