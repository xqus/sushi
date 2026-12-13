# Snapdragon cameras run through libcamera, which apps reach through
# PipeWire's libcamera backend.

if sushi-hw-aarch64-qualcomm; then
  sushi-pkg-add pipewire-libcamera
fi
