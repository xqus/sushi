echo "Give the HP OmniBook Ultra 14 working speakers and microphones"

# See install/hardware/hp/fix-hp-omnibook-ultra-14-speakers.sh. Migrations run
# once per user, so a later user finds the package installed and leaves the
# machine as it is.
if ! sushi-hw-aarch64-qualcomm || ! sushi-hw-match-device-tree hp,omnibook-ultra-kg0xxx || sushi-pkg-present hp-omnibook-ultra-14-audio; then
  exit 0
fi

sushi-pkg-add hp-omnibook-ultra-14-audio
sushi-state set reboot-required
