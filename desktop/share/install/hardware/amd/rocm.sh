# AMD's counterparts of nvidia-smi: rocminfo, amd-smi, and rocm-smi-lib, which btop's GPU panel reads AMD cards through.
# The HIP runtime comes with ollama-rocm, the one thing here that uses it.
if sushi-hw-x86 && sushi-hw-pci --class 03 '1002:*'; then
  SUSHI_PKG_DEFER=1 sushi-pkg-add rocminfo amdsmi rocm-smi-lib
fi
