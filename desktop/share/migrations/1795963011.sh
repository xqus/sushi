echo "Show an agent's logo on its own in the titlebar of its terminal"

# An agent's launcher icon is its logo in a terminal window, which on the
# titlebar of that terminal is a window inside a window. The launchers Sushi
# ships now name the logo alone for titlebars; the ones already installed are
# copies, so each gets the line its shipped launcher has. A launcher that names
# an icon for titlebars already, or that Sushi doesn't ship, is left alone.
applications=$HOME/.local/share/applications

for shipped in "$SUSHI_PATH"/applications/*.desktop "$SUSHI_PATH"/default/applications/sushi-agent-*.desktop; do
  installed=$applications/${shipped##*/}
  [[ -f $installed ]] || continue

  if key=$(grep -m1 '^X-Sushi-Titlebar-Icon=' "$shipped") && ! grep -q '^X-Sushi-Titlebar-Icon=' "$installed"; then
    KEY=$key awk '!done && /^Icon=/ { print; print ENVIRON["KEY"]; done = 1; next } { print }' "$installed" >"$installed.sushi-migrate" &&
      cat "$installed.sushi-migrate" >"$installed"
    rm -f "$installed.sushi-migrate"
  fi
done

# Drawing the icon set puts the logos where titlebars look for them right away,
# where they would otherwise wait for the next theme switch.
sushi-theme-set-icons || true
