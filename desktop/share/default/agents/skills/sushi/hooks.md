# Automation Hooks

Read this before setting up scripts that run on system events (theme changes,
updates, boot, low battery, etc.).

Hooks live in `~/.config/sushi/hooks/<name>.d/` — one directory per event,
holding any number of independent scripts. Install with
`sushi hook install <name> <script>` (copies the script in and makes it
executable). The runner also executes a flat `~/.config/sushi/hooks/<name>`
file first, if one exists.

```
~/.config/sushi/hooks/
├── battery-low.d/          # Low battery (percentage in $1)
├── font-set.d/             # After font change (font name in $1)
├── post-boot.d/            # After the desktop starts
├── post-update.d/          # Late in `sushi update`, after packages, AUR, composer and mise
└── theme-set.d/            # After theme change (theme slug in $1)
```

Example hook script:
```bash
#!/bin/bash
THEME_NAME=$1
echo "Theme changed to: $THEME_NAME"
# Add custom actions here
```

Hooks run as your user with your PATH. `post-update` runs inside `sushi update`'s sudo authorization, so a hook that invokes `sudo` does not prompt again; it comes after pacman, the allowlisted AUR packages, composer and mise, and before the boot-loader step.
