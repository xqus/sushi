echo "Install ori (OpenRouter's agent harness) via mise wrapper"

if [[ ! -f $HOME/.local/state/sushi/preinstalls-removed ]]; then
  sushi-mise-install github:OpenRouterLabs/ori-releases ori
fi
