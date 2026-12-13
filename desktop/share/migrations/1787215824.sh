echo "Install hey (hey-cli) via mise wrapper"

if [[ ! -f $HOME/.local/state/sushi/preinstalls-removed ]]; then
  sushi-mise-install github:basecamp/hey-cli hey
fi
