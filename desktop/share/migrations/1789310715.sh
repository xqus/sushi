echo "Install cf (Cloudflare CLI) via mise wrapper"

if [[ ! -f $HOME/.local/state/sushi/preinstalls-removed ]]; then
  sushi-mise-install npm:cf cf
fi
