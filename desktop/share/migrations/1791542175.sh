echo "Install Gliff, the Hyprland remote desktop over SSH"

# Gliff has no aarch64 build (install/sushi-x86_64-only.packages).
if sushi-hw-x86; then
  sushi-pkg-add gliff
fi
