echo "Install Gliff on aarch64, now that Sushi's repositories build it there"

if sushi-hw-aarch64; then
  sushi-pkg-add gliff
fi
