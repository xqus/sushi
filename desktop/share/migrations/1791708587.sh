echo "Install Signed, the PDF signing app"

if [[ ! -f $HOME/.local/state/sushi/preinstalls-removed ]]; then
  sushi-pkg-add signed
fi
