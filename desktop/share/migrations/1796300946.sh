echo "Make Bluetooth Xbox controllers work out of the box on linux-sushi"

sushi-pkg-present linux-sushi || exit 0

# Already set up, through the Xbox installer or the move off xpadneo-dkms just before this.
if sushi-pkg-present xpadneo || sushi-pkg-present xpadneo-dkms; then
  exit 0
fi

# Kernels are the packages owning a modules.builtin, which the tree kernel-modules-hook keeps for the running one is not.
kernels=$(pacman -Qqo /usr/lib/modules/*/modules.builtin 2>/dev/null | sort -u || true)
if [[ -z $kernels ]]; then
  echo "Waiting for the kernel package to finish installing"
  exit 75
fi
# Another kernel needs DKMS, which stays a choice in Install > Gaming > Xbox Controllers.
[[ $kernels == "linux-sushi" ]] || exit 0

# A kernel pinned with IgnorePkg never moves in step with the module package, which would then block updates.
while read -r pattern; do
  case linux-sushi in $pattern) exit 0 ;; esac
done < <(LC_ALL=C pacman-conf IgnorePkg 2>/dev/null || true)

installed=$(pacman -Q linux-sushi | cut -d' ' -f2)
offered=$(pacman -Si linux-sushi-xpadneo 2>/dev/null | grep -o -m1 'linux-sushi=[^ ]*' || true)

if [[ $offered != "linux-sushi=$installed" ]] || ! pacman -Si xpadneo &>/dev/null; then
  echo "Waiting for linux-sushi-xpadneo $installed to reach this machine's packages"
  exit 75
fi

sushi-pkg-add linux-sushi-xpadneo xpadneo
