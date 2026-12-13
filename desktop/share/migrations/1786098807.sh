echo "Relink agent skill symlinks to default/agents/skills/sushi"

mkdir -p ~/.agents/skills ~/.claude/skills ~/.codex/skills ~/.pi/agent/skills
ln -sfn "$SUSHI_PATH/default/agents/skills/sushi" ~/.agents/skills/sushi
ln -sfn "$SUSHI_PATH/default/agents/skills/sushi" ~/.claude/skills/sushi
ln -sfn "$SUSHI_PATH/default/agents/skills/sushi" ~/.codex/skills/sushi
ln -sfn "$SUSHI_PATH/default/agents/skills/sushi" ~/.pi/agent/skills/sushi
