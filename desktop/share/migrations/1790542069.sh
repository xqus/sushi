echo "Install Hype, the Markdown presentation app"

if [[ ! -f $HOME/.local/state/sushi/preinstalls-removed ]]; then
  sushi-pkg-add hype
fi
