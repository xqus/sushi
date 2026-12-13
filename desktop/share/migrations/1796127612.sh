echo "Move the agent account dispatchers to ~/.local/state/sushi"

# ~/.local/share/sushi is a link to /usr/local/share/desktop on an install upgraded
# from Sushi 3, where the dispatchers can't be written. Any an earlier release
# wrote in the old directory stay: a session from before this has only those.
pam_env=/etc/security/pam_env.conf
if grep -qF '@{HOME}/.local/share/sushi/agent-accounts/bin' "$pam_env"; then
  sudo sed -i 's|@{HOME}/\.local/share/sushi/agent-accounts/bin|@{HOME}/.local/state/sushi/agent-accounts/bin|' "$pam_env"
fi

sushi-agent-account-dispatch
