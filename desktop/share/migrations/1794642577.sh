echo "Open Slack with its own launcher again, now that Slack theme sync is gone"

# Theme sync replaced Slack's launcher with one that runs sushi-launch-slack,
# which no longer exists. Slack 4.53 refuses the debugging pipe it relied on.
override="$HOME/.local/share/applications/slack.desktop"
if [[ -f $override ]] && grep -qE '^Exec=sushi-launch-slack( |$)' "$override"; then
  if [[ -f $override.before-sushi ]]; then
    mv "$override.before-sushi" "$override"
  else
    rm "$override"
  fi
  update-desktop-database "${override%/*}"
fi
rm -rf "$HOME/.local/state/sushi/slack"
