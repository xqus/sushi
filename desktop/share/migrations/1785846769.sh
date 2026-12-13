echo "Install default coding agent mise wrappers"

if [[ ! -f $HOME/.local/state/sushi/preinstalls-removed ]]; then
  sushi-mise-install github:can1357/oh-my-pi omp
  sushi-mise-install npm:@xai-official/grok grok
  sushi-mise-install crush
elif [[ -f $HOME/.local/bin/omp ]] && grep -Eq 'mise use -g .*"oh-my-pi"' "$HOME/.local/bin/omp"; then
  rm -f "$HOME/.local/bin/omp"
fi
