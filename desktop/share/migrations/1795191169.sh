echo "Install Flowtunes, endless music in the genre you pick"

if [[ ! -f $HOME/.local/state/sushi/preinstalls-removed ]]; then
  sushi-pkg-add flowtunes
fi
