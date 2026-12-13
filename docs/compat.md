# Compatibility layer: the old "omarchy" names that stay

Everything that is ours was renamed `omarchy` -> `sushi` (`branding/rename-omarchy.py`).
About 25 installed third-party programs (built before the rename, no source here) have
the old names compiled in. This small layer keeps them working. `compat/install-compat.sh`
creates it; `install.sh` runs it. Nothing else called omarchy may exist outside this list,
the upstream URLs/attribution, and files the third-party packages own.

## Who needs what (from `strings` on the installed binaries)

| Program(s) | Old names it uses |
|---|---|
| aether, cliamp, disktree, fantasi, flowtunes, folio, gliff, hype, monologue, omacalc, omacut, omaview, omawrite, owe/owed, signed, voxtype | env `OMARCHY_PATH` |
| aether, disktree, flowtunes, folio, gliff, hype, monologue, omacut, omaview, owe/owed, signed, voxtype | `~/.config/omarchy`, `~/.local/state/omarchy` (`current/theme/*`, `current/background`, `language`, `settings`, `themes`, `agent-local`, `defaults/editor`, `plugins`) |
| owed | `$OMARCHY_PATH/bin/omarchy-shell`, `omarchy-theme-bg-next`, `omarchy-theme-bg-boot-intro` (owed.service); shell plugin id `omarchy.background` |
| voxtype | `/usr/share/omarchy/bin/omarchy-shell`, `omarchy-shell`, `omarchy-restart-shell`, `omarchy-reminder`, `omarchy-models`, `omarchy-default-agent`; its plugin copy calls `omarchy-launch-floating-terminal-with-presentation`, `omarchy-install-dictation-voxtype` |
| fantasi | `omarchy-launch-or-focus`, `omarchy-models` |
| folio | `omarchy-launch-editor.desktop` (desktop id), `~/.local/state/omarchy/defaults/editor` |
| flowtunes | `omarchy-models`, `~/.local/state/omarchy/agent-local` |
| quickshell/qs, fastfetch, mise, usage, omasnap, hype, cliamp | nothing that needs a link (URLs, internal symbols, `OMARCHY_OCR_LANGS` for omasnap) |

voxtype's `--omarchy-link-settings-plugin` / `VOXTYPE_OMARCHY_*` are voxtype's own option
names, not commands of ours. `aether`'s `omarchy-update` string is a label in a list of
apps, not a call, so no link.

## What the layer is

* **Environment**: `/etc/profile.d/sushi.sh` and `/usr/local/share/uwsm/env.d/10-sushi`
  export `SUSHI_PATH` and, with the same value, `OMARCHY_PATH`.
  Env names that third-party binaries read and that our scripts also use are not
  renamed: `OMARCHY_OCR_LANGS`, `OMARCHY_THEME_SKIP_BACKGROUND`, `OMARCHY_SHELL_IPC_TIMEOUT`,
  `OMARCHY_LOOK_*`.
* **Commands** (`compat/commands.txt`): `/usr/local/bin/omarchy-<x>` -> `sushi-<x>` symlinks
  for exactly: shell, restart-shell, reminder, models, theme-bg-next, theme-bg-boot-intro,
  launch-editor, launch-or-focus, default-agent, launch-floating-terminal-with-presentation,
  install-dictation-voxtype. The same names exist in the tree's `bin/`
  (`/usr/local/share/desktop/bin/omarchy-<x>` -> `/usr/local/bin/omarchy-<x>`).
  `omarchy-shell` is a small wrapper (`compat/bin/omarchy-shell`), not a symlink: it
  rewrites `omarchy.<x>` plugin ids in its arguments to `sushi.<x>` (owed sends
  `omarchy.background`) and calls `sushi-shell`.
* **Desktop id**: `/usr/local/share/applications/omarchy-launch-editor.desktop` (Exec=sushi-launch-editor).
* **Directories**: `~/.config/omarchy` -> `sushi`, `~/.local/state/omarchy` -> `sushi`,
  `~/.cache/omarchy` -> `sushi`, `/var/lib/omarchy` -> `sushi` (symlinks; the real data is
  under the new names). `/usr/share/omarchy` -> `/usr/local/share/desktop`.
* **Browser native-messaging hosts** `com.omarchy.copy_url` / `com.omarchy.ytdlp` in
  `~/.config/<browser>/NativeMessagingHosts/` keep their old file names (installed
  extensions may still ask for them); they point at the renamed host scripts.
* **voxtype's package files** (`/usr/share/voxtype/omarchy-plugin`, `~/.local/state/voxtype/omarchy-plugin.json`,
  `~/.config/voxtype/config.toml` `icon_theme = "omarchy"`) are owned by voxtype; untouched.

## Removing it

When a program is rebuilt without the old names, drop its line from `commands.txt` and
delete the link. When none is left, delete `compat/`, the two `OMARCHY_PATH` lines and
the old-name directory links.

## Not renamed, on purpose

URLs/hosts of upstream (`omarchy.org`, `omarchy.<tld>`, `omacom.io`, `github.com/omacom/omarchy`,
37signals), `README.md` and `LICENSE-omarchy` (attribution), `assets/`, binaries,
`system/capture.sh` (history of the removed upstream packages), and the install.sh filter for
upstream package names.
