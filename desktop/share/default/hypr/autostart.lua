hl.on("hyprland.start", function()
  -- Slow app launch fix -- set systemd and D-Bus activation vars before
  -- starting session services.
  hl.exec_cmd("dbus-update-activation-environment --systemd --all")

  hl.exec_cmd("sushi-launch-shell")
  hl.exec_cmd("sushi-provision-first-run")
  -- The hidden browser keeps the environment it starts with all session, and a
  -- queued command may need the browser closed, so it starts after both and
  -- out of the way of the first frame.
  hl.exec_cmd("dbus-update-activation-environment --systemd --all; sushi-provision-next-boot; sleep 2; systemctl --user start sushi-browser-prewarm.service")
  hl.exec_cmd("sushi-powerprofiles-init")
  hl.exec_cmd("sushi-hyprland-software-rendering")
  hl.exec_cmd(o.launch("sushi-hyprland-monitor-watch"))

  -- Defer background daemons that aren't needed for the first frame so
  -- sushi-shell brings up the desktop without competing for CPU and I/O.
  -- Encrypted drives unlock with their keyfile or ask for their password in the shell (sushi-drive-unlock).
  hl.exec_cmd("sleep 2 && " .. o.launch("sushi-drive-automount"))

  -- Run post-boot hooks after startup config has loaded.
  hl.exec_cmd("sleep 2 && sushi-hook post-boot")
end)
