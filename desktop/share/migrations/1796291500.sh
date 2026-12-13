echo "Swap stock Mesa and vulkan-asahi to mesa-aurora and vulkan-aurora for linux-aurora 7.3+"

# The update that ships bin/sushi-update-apple-graphics still executes the
# previous bin/sushi-update in memory, which does not call it directly yet.
# Running it here covers that first update before reboot; bin/sushi-update
# also calls it directly so later 7.2 -> 7.3 upgrades are covered too.
sushi-update-apple-graphics
