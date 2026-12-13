echo "Install oh-my-pi (omp) via mise wrapper"

if [[ ! -f $HOME/.local/state/sushi/preinstalls-removed ]]; then
  sushi-mise-install github:can1357/oh-my-pi omp
fi
