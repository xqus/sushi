# Enable Flexible Return and Event Delivery on Intel Panther Lake.

# Left alone once set, so a rerun is not a boot image change to rebuild for.
if sushi-hw-intel-ptl && [[ $(sushi-boot-cmdline get intel-panther-lake-fred) != *fred=on* ]]; then
  sushi-boot-cmdline set intel-panther-lake-fred fred=on
fi
