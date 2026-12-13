echo "Remove the launchers of local image, video and music models"

# Image, video and music models no longer get a launcher of their own: Fantasi
# lists them itself. The sync takes away the ones made before that, and leaves
# the coding models' alone. Without sushi-local-ai no model can be read.
if sushi-cmd-present sushi-local-ai; then
  sushi-models-launchers
fi
