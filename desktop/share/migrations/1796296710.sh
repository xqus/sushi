echo "Install sushi-boot-secure for opt-in UEFI Secure Boot"

# sushi-boot-secure has no aarch64 build (install/sushi-x86_64-only.packages).
if sushi-hw-x86; then
  sushi-pkg-add sushi-boot-secure
fi
