echo "Install Kimi coding agent mise wrapper"

if [[ ! -f $HOME/.local/state/sushi/preinstalls-removed ]] && sushi-cmd-missing kimi; then
  sushi-mise-install npm:@moonshot-ai/kimi-code kimi
fi
