echo "Relink agent skills for the sushi-diagnose-crash rename"

# diagnose-crash became sushi-diagnose-crash. Relinking drops the links to
# the old name and adds the new one.
"$SUSHI_PATH/bin/sushi-agent-skills-link"
