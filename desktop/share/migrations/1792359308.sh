echo "Let Chromium use the cameras of Snapdragon laptops through PipeWire"

if sushi-hw-aarch64-qualcomm; then
  source "$SUSHI_PATH/install/hardware/qualcomm/camera.sh"
  sushi-install-camera

  echo "Log out and back in to load the PipeWire camera backend."
fi
