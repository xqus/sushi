echo "Install missing headers for the Sushi or T2 kernel"

# Fresh ISO installs mark earlier migrations complete, so the kernel migration
# cannot repair headers omitted by those installers. Package installation is
# idempotent when another user has already applied this repair.
for kernel in linux-sushi linux-t2; do
  if sushi-pkg-present "$kernel"; then
    sushi-pkg-add "$kernel-headers"
  fi
done
