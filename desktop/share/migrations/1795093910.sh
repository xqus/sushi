echo "Relink agent skills for the sushi-make-* and sushi-contribute skills"

# web-game and sushi-app became sushi-make-game and sushi-make-app, and
# sushi-make-theme, sushi-make-plugin and sushi-contribute are new.
# Relinking drops the links to the old names and adds the new ones.
"$SUSHI_PATH/bin/sushi-agent-skills-link"
