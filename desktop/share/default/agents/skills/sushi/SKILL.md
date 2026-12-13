---
name: sushi
description: >
  REQUIRED for end-user customization of a Sushi desktop, and when editing ANY file in ~/.config/
  (hypr, sushi, alacritty, foot, kitty, ghostty). Triggers: Hyprland, keybindings, monitors, window
  rules, gaps, borders, blur, opacity, animations, workspaces, the bar, dock and widgets, themes, fonts,
  backgrounds, terminal config, default apps (browser, terminal, editor), web apps, installing software,
  environment variables, keyboard layouts, language, power profiles, night light, idle, lock screen,
  screenshots, screen recording, reminders, and user-facing sushi commands. Not for Sushi source
  development (`sushi dev link`). Making a new theme, shell plugin, app, or game follows
  sushi-make-theme, sushi-make-plugin, sushi-make-app, or sushi-make-game instead, and
  reporting a bug or contributing upstream follows sushi-contribute.
---

# Sushi Skill

Manage [Sushi](https://github.com/xqus/sushi) (a fork of [Omarchy](https://omarchy.org/)) Linux systems - a beautiful, fun, agentic Arch Linux distribution with Hyprland.

This skill is for end-user customization on installed systems.
It is not for contributing to Sushi source code.

## Topic Guides

Deeper instructions for common areas live next to this file. Read the
matching guide before starting:

- [`hyprland.md`](hyprland.md) - keybindings, monitors, window look and feel, keyboard and touchpad, window rules
- [`shell.md`](shell.md) - the Sushi shell: bar layout, dock, built-in widgets, idle behavior
- [`theming.md`](theming.md) - switching and tweaking themes, backgrounds, fonts, icons, and the boot screen
- [`apps.md`](apps.md) - default apps, web app and TUI launchers, installing and removing software
- [`system.md`](system.md) - environment variables, toggles, language, power, network, audio, security, updates
- [`hooks.md`](hooks.md) - automation hooks that run on system events
- [`capture.md`](capture.md) - screenshots, screen recordings, OCR and QR capture, and file sharing

Making something new has a skill of its own: `sushi-make-theme`, `sushi-make-plugin`, `sushi-make-app`, and `sushi-make-game`. Reporting a bug or contributing a fix upstream follows `sushi-contribute`.

## Critical Safety Rules

For privileged commands, follow the Privilege Escalation rules below: `sudo` when a terminal is available for the password prompt, `pkexec` with a reason for its dialog when it is not. Do not wrap commands that already manage privilege elevation themselves.

**For end-user customization tasks, NEVER modify anything in `/usr/local/share/desktop/`** - but READING is safe and encouraged.

This directory is owned by the sushi package. Any local changes will be
overwritten on the next `sushi update`.

```
/usr/local/share/desktop/     # READ-ONLY - NEVER EDIT (reading is OK)
├── bin/                    # Command source (packaged binaries are on PATH)
├── config/                 # Default config templates
├── themes/                 # Stock themes
├── default/                # System defaults
├── shell/                  # Sushi shell source and defaults
├── migrations/             # Update migrations
└── install/                # Installation scripts
```

**Reading `/usr/local/share/desktop/` is SAFE and useful** - do it freely to:
- Understand how sushi commands work: `sushi theme set --help` or `cat $(which sushi-theme-set)`
- See default configs before customizing: `cat "$SUSHI_PATH/config/sushi/shell.json"`
- Check stock theme files to copy for customization
- Reference default hyprland settings: `cat /usr/local/share/desktop/default/hypr/*`

**Always use these safe locations instead:**
- `~/.config/` - User configuration (safe to edit)
- `~/.config/sushi/themes/<custom-name>/` - Custom themes
- `~/.config/sushi/hooks/` - Custom automation hooks

If the request is to develop Sushi itself, this skill is out of scope. Follow repository development instructions instead of this skill.

## Privilege Escalation

For an interactive script or command run in a visible terminal, use `sudo` for
privileged work. Sushi may grant passwordless `sudo` access to particular
commands, and the terminal is the appropriate place to request a password
when one is needed.

Use `pkexec` only when the caller cannot interact with a terminal or cannot
enter a password there, such as a command launched by an agent or a graphical
background process. Do not replace `sudo` with `pkexec` merely because a
command changes system state.

The one exception is installing an app Sushi curates (a coding agent, an
_Install > CLI_ tool, `gh`, an AI desktop app): use `sushi-pkg-add-curated`,
from a terminal or not. Its polkit action is what lets the machine's own
session install without a password while SSH still asks, which `sudo` can't
tell apart.

When you run `pkexec` yourself, give the password dialog a reason. Without one, the dialog shows who is asking (when it can tell) and the command, shortened once the command gets long. That tells the person what will run, but not why. Set the reason directly before `pkexec`, in the same shell command, using one array for both:

```bash
cmd=(install -d -m 0755 /etc/myapp)
sushi-shell -q sushi.polkit expect "${cmd[*]}" "Claude needs a system configuration directory for MyApp"
pkexec "${cmd[@]}"
```

The reason appears only on a prompt whose command line matches the one you gave it. That is the command after `pkexec`, with each argument joined by single spaces. A bare program name also matches the full path pkexec finds for it. Keep `pkexec`'s own options out of the array (`pkexec --user postgres "${cmd[@]}"`), because they are not part of the command line. The array keeps the two in step. Typing the command twice may not match, because globs, `$` and quoting expand differently inside a string. If they don't match, nothing fails: the dialog just has no reason. The reason replaces the line that names who is asking, and it is shown on a single line, so name yourself and keep it short. Your command still appears on its own line beneath the reason, so don't repeat it. A reason is used once, by the next matching prompt within a minute, and only the latest one is kept. Give each `pkexec` its own reason, and run them one at a time.

## System Architecture

Sushi is built on:

| Component | Purpose | Config Location |
|-----------|---------|-----------------|
| **Arch Linux** | Base OS | `/etc/`, `~/.config/` |
| **Hyprland** | Wayland compositor/WM | `~/.config/hypr/` |
| **Sushi shell** | Bar, dock, notifications, panels, OSD (Quickshell) | `~/.config/sushi/shell.json` |
| **Launcher/menus** | Quickshell menu | `~/.config/sushi/extensions/sushi-menu.jsonc` |
| **foot** (default), Alacritty, Kitty, Ghostty | Terminals | `~/.config/<terminal>/` |
| **UWSM** | Session and its environment | `~/.config/uwsm/env.d/` |

The default apps are foot, Google Chrome, Plain (editor), Yazi (files; pcmanfm-qt for folder links), and Omaview (images, video, music); [`apps.md`](apps.md) has the full list and how to change each.

## Command Discovery

Sushi ships a single `sushi` CLI that dispatches to all `sushi-*` binaries via `sushi <group> <action>`. Always prefer this form — it is self-documenting and stable. The underlying `sushi-*` binaries still exist on `PATH` and remain safe to read for source. The one exception is diagnostics: run `sushi-debug --no-sudo --print` directly. On a package install it lives outside the directory the `sushi` router searches, so `sushi debug` can fail there with "Unknown Sushi command".

```bash
# List every documented command and its summary (--all includes hidden commands)
sushi commands

# Show the commands inside a group
sushi theme --help
sushi refresh --help
sushi restart --help

# Show help for a specific command (does not execute it)
sushi theme set --help

# Machine-readable listing (binary, route, summary, args, aliases)
sushi commands --json

# Read a command's source to understand it
cat $(which sushi-theme-set)
```

### Command Groups

Run `sushi --help` for the full list. The most common groups:

| Group | Purpose | Example |
|-------|---------|---------|
| `sushi default` | Default browser, terminal, editor, dictation, agent | `sushi default browser firefox` |
| `sushi refresh` | Reset config to defaults (backs up first) | `sushi refresh shell` |
| `sushi restart` | Restart a service/app | `sushi restart shell` |
| `sushi toggle` | Toggle feature on/off | `sushi toggle idle` |
| `sushi theme` | Theme and background | `sushi theme set <name>` |
| `sushi font` / `icons` | Monospace font, app icon set | `sushi font set <name>` |
| `sushi bar` / `dock` | Bar and dock layout | `sushi bar position bottom` |
| `sushi hyprland` | Windows, monitors, layouts | `sushi hyprland monitor scaling --monitor DP-1 1.5` |
| `sushi display` | Text scaling everywhere | `sushi display text size 14` |
| `sushi device` | Touchpad, touchscreen, keyboard top row | `sushi device touchpad off` |
| `sushi plugin` | Manage/clone shell plugins | `sushi plugin clone sushi.clock` |
| `sushi hook` | Install automation hooks | `sushi hook install theme-set <script>` |
| `sushi install` / `remove` | Curated software installers | `sushi install browser firefox` |
| `sushi pkg` | Package management | `sushi pkg add <pkg>` |
| `sushi webapp` / `tui` | Launchers for web apps and terminal apps | `sushi webapp install` |
| `sushi launch` | Launch apps | `sushi launch browser` |
| `sushi capture` | Screenshots, recordings, OCR, QR | `sushi capture screenshot` |
| `sushi language` / `region` | Display language, date and number formats | `sushi language da` |
| `sushi powerprofiles` | Power profile per power source | `sushi powerprofiles set battery power-saver` |
| `sushi setup` | Interactive setup wizards | `sushi setup security fingerprint` |
| `sushi agent` | Coding agents, accounts, local models | `sushi agent account list` |
| `sushi reminder` | Desktop notification reminders | `sushi reminder 15 "Pickup Jack"` |
| `sushi update` / `snapshot` | System updates and snapshots | `sushi update` |

## Configuration Locations

Hyprland config lives in `~/.config/hypr/` — see [`hyprland.md`](hyprland.md).
The Sushi shell (bar, notifications, plugins, idle) is configured in
`~/.config/sushi/shell.json` — see [`shell.md`](shell.md).

### Terminals

```
~/.config/alacritty/alacritty.toml
~/.config/foot/foot.ini
~/.config/kitty/kitty.conf
~/.config/ghostty/config
```

**Command:** `sushi restart terminal`

### Other Configs

| App | Location |
|-----|----------|
| btop | `~/.config/btop/btop.conf` |
| fastfetch | `/etc/fastfetch/config.jsonc` default; `~/.config/fastfetch/config.jsonc` user override |
| lazygit | `~/.config/lazygit/config.yml` |
| starship | `~/.config/starship.toml` |
| git | `~/.config/git/config` (name and email: `sushi setup git`) |
| tmux | `~/.config/tmux/tmux.conf` (`sushi restart tmux`) |
| Shell aliases and exports | `~/.bashrc` |
| Desktop environment variables | `~/.config/uwsm/env.d/` (see [`system.md`](system.md)) |
| Which app opens a file type | `~/.config/mimeapps.list` (see [`apps.md`](apps.md)) |

## Safe Customization Patterns

### Edit User Config Directly

For simple changes, edit files in `~/.config/`:

```bash
# 1. Read current config
cat ~/.config/hypr/bindings.lua

# 2. Backup before changes
cp ~/.config/hypr/bindings.lua ~/.config/hypr/bindings.lua.bak.$(date +%s)

# 3. Make changes with Edit tool

# 4. Apply changes
# - Hyprland: auto-reloads on save, but MUST validate with `hyprctl reload` and `hyprctl configerrors`
# - Sushi shell: shell.json and user plugin code under ~/.config/sushi/plugins/ hot-reload on save
# - Menus/launcher: ~/.config/sushi/extensions/sushi-menu.jsonc hot-reloads on save
# - Terminals: apply with `sushi restart terminal` (reloads running terminals; foot picks changes up in new windows)
```

### Reset to Defaults -- ALWAYS SEEK USER CONFIRMATION BEFORE RUNNING

When customizations go wrong:

```bash
# Reset specific config (creates backup automatically)
sushi refresh shell
sushi refresh hyprland

# The refresh command:
# 1. Backs up current config with timestamp
# 2. Copies default from $SUSHI_PATH/config/
# 3. Restarts the component where the refresh needs it (e.g. `refresh shell`)
```

## System Commands

```bash
sushi update                  # Full system update
sushi version                 # Show Sushi version
sushi-debug --no-sudo --print # Debug info (ALWAYS use these flags)
sushi system lock             # Lock screen
sushi system shutdown         # Shutdown
sushi system reboot           # Reboot
sushi system logout           # Log out
sushi system firmware         # Reboot into the BIOS/UEFI setup
```

**IMPORTANT:** Always run `sushi-debug` with `--no-sudo --print` flags to avoid interactive sudo prompts that will hang the terminal.

## Troubleshooting

```bash
# Get debug information (ALWAYS use these flags to avoid interactive prompts)
sushi-debug --no-sudo --print

# Reset specific config to defaults
sushi refresh <app>

# Refresh specific config file
# config-file path is relative to ~/.config/
# eg. `sushi refresh config hypr/hyprland.lua` will refresh ~/.config/hypr/hyprland.lua
sushi refresh config <config-file>

# Reset every Sushi config in $HOME to defaults (destructive)
sushi reinstall configs

# Reinstall all Sushi packages and reset every config (nuclear option;
# interactive, needs sudo and a visible terminal, offers a reboot)
sushi reinstall
```

Both reinstalls wipe customizations: confirm with the user before running either.

## Decision Framework

When user requests system changes:

1. **Is it a stock sushi command?** Use it directly
2. **Is it a config edit?** Edit in `~/.config/`, never `/usr/local/share/desktop/`
3. **Is it a theme customization?** Follow [`theming.md`](theming.md); overlay or fork into `~/.config/sushi/themes/`, never edit a stock theme
4. **Is it automation?** Follow [`hooks.md`](hooks.md); use `sushi hook install` and the hook `.d` directories
5. **Is it a package install?** Prefer a curated `sushi install ...` when one exists, else `sushi pkg add <pkgs...>` (or `sushi pkg aur add <pkgs...>` for AUR-only packages); see [`apps.md`](apps.md)
6. **Is it which app opens something?** Use `sushi default ...` or `xdg-mime`; see [`apps.md`](apps.md)
7. **Is it an environment variable?** `~/.bashrc` for terminals, `~/.config/uwsm/env.d/` for the desktop; see [`system.md`](system.md)
8. **Is it built-in shell/plugin code?** Follow [`shell.md`](shell.md); clone it with `sushi plugin clone`, never edit the packaged copy
9. **Unsure if command exists?** Run `sushi commands` (or `sushi <group> --help` for one group)

### Reminder Requests

When the user asks to set a reminder, use `sushi reminder <minutes> [message]` directly. Convert natural language durations to minutes and title-case short reminder labels when appropriate.

```bash
sushi reminder 15 "Pickup Jack"
sushi reminder 60 "Check laundry"
sushi reminder show
sushi reminder clear
```

## Out of Scope

This skill intentionally does not cover Sushi source development. Do not use this skill for:
- Editing files in `/usr/local/share/desktop/` (`bin/`, `config/`, `default/`, `shell/`, `themes/`, `migrations/`, etc.)
- Creating or editing migrations
- Running `sushi dev ...` commands

## Example Requests

- "Change my theme to catppuccin" -> `sushi theme set catppuccin`
- "Add a keybinding for Super+E to open file manager" -> Check existing bindings first, then use `o.rebind` to replace one or `o.bind` to add one in `~/.config/hypr/bindings.lua`
- "Configure my external monitor" -> `sushi hyprland monitor scaling|resolution|rotate --monitor <name> ...`; edit `~/.config/hypr/monitors.lua` only for the extras in hyprland.md (disabled outputs, 10-bit, VRR, unlisted modes)
- "Make the window gaps smaller" -> Edit `~/.config/hypr/looknfeel.lua` (`sushi hyprland window gaps toggle` turns them off entirely)
- "Make windows square" -> `sushi hyprland corners sharp`
- "Turn on night light" -> `sushi toggle nightlight` (for a schedule, see `system.md`: hyprsunset must also be started from `autostart.lua`)
- "Make Firefox my default browser" -> `sushi default browser firefox` (installs it first if it's missing)
- "Use Ghostty instead of foot" -> `sushi install terminal ghostty` (installs it and makes it the default)
- "Open PDFs in another app" -> `xdg-mime default <app>.desktop application/pdf`
- "Add YouTube as an app" -> `sushi webapp install "YouTube" https://youtube.com <icon-url>`
- "Show a 12-hour clock" -> `sushi bar set sushi.clock format "h:mm AP"`
- "Move the bar to the bottom" -> `sushi bar position bottom`
- "Keep my laptop awake" -> `sushi toggle idle stay-awake`
- "Add a Danish keyboard layout" -> `kb_layout = "us,dk"` in `~/.config/hypr/input.lua` (or `sushi setup keyboard`)
- "Set an environment variable for all apps" -> A file in `~/.config/uwsm/env.d/`, applied at next login
- "Make text bigger everywhere" -> `sushi display text size <9-20>`
- "Set a reminder to pickup jack in 15 minutes" -> `sushi reminder 15 "Pickup Jack"`
- "Show my reminders" -> `sushi reminder show`
- "Clear all reminders" -> `sushi reminder clear`
- "Customize the catppuccin theme colors" -> Overlay: put an edited `colors.toml` in `~/.config/sushi/themes/catppuccin/`, then re-apply the theme (see `theming.md`)
- "Run a script every time I change themes" -> Install it with `sushi hook install theme-set <script>`
- "Change how workspace labels are rendered" -> Clone `sushi.workspaces`, which switches the bar to `<username>.workspaces`, then edit the clone
- "Lock after ten minutes" -> Set `idle.lock` to `600` in `~/.config/sushi/shell.json`
- "Reset shell/bar to defaults" -> `sushi refresh shell`
- "Record my screen" -> `sushi screenrecord --fullscreen`, then `sushi screenrecord --stop-recording` (see `capture.md`)
- "Report this bug to Sushi" -> Follow the sushi-contribute skill
