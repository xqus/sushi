echo "Add launchers for the agent harnesses already installed"

# Installing a harness now adds a launcher of its own beside Agent, as signing
# in to a subscription does. Harnesses installed before that get theirs here,
# leaving any launcher already in place alone.
for entry in "$SUSHI_PATH"/default/applications/sushi-agent-*.desktop; do
  name=${entry##*/}
  agent=${name#sushi-agent-}
  agent=${agent%.desktop}
  [[ -f $HOME/.local/share/applications/$name ]] && continue
  if sushi-default-agent --installed "$agent" 2>/dev/null; then
    sushi-agent-launcher "$agent"
  fi
done

# Drawing the icon set links the launchers' new icons in right away, where they
# would otherwise wait for the next theme switch.
sushi-theme-set-icons || true
