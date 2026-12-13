echo "Remove agent launchers left for agents that are not installed"

# 1794931275 gave a launcher to every agent found on PATH. Coming from 4.5 it
# ran while Sushi's lazy mise shims still put every declared agent there, and
# 1795441383 then installed only the agents in use. The rest kept a launcher
# that installs the agent with no prompt when clicked, so those go.
applications="$HOME/.local/share/applications"
removed=false

# The upgrade from Sushi 3 runs migrations without mise's shims on PATH, and
# an agent the user's own mise config installs is found only there.
PATH="$PATH:${MISE_SHIMS_DIR:-${MISE_DATA_DIR:-${XDG_DATA_HOME:-$HOME/.local/share}/mise}/shims}"

for launcher in "$applications"/sushi-agent-*.desktop; do
  [[ -f $launcher && ! -L $launcher ]] || continue
  agent=${launcher##*/sushi-agent-}
  agent=${agent%.desktop}
  # Only an unchanged copy of Sushi's launcher goes. One the user edited, to
  # run the agent in a container say, is theirs.
  cmp -s "$launcher" "$SUSHI_PATH/default/applications/sushi-agent-$agent.desktop" || continue
  sushi-default-agent --installed "$agent" 2>/dev/null && continue
  rm -f "$launcher"
  removed=true
done

if $removed; then
  update-desktop-database "$applications" 2>/dev/null || true
fi
