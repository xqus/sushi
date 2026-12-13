# sushi

Self-contained Arch + Hyprland desktop, converted from Omarchy 4.6.0 (Dec 2026).
No dependency on Omarchy's packages, repo or servers.

- `desktop/share`  frozen desktop tree -> `/usr/local/share/desktop`
- `desktop/bin`    commands -> `/usr/local/bin`
- `desktop/systemd-user` user units
- `config/`        files for `~/.config` (and `bashrc`)
- `system/root` captured system files, `system/overlay` hand-made ones, `system/capture.sh` regenerates root
- `packages.txt`   explicitly installed packages at conversion time

Status: work in progress. Theme: tokyo-night. Rules: no secrets in this repo.

## Credits

The desktop tree under `desktop/` is derived from [Omarchy](https://github.com/omacom/omarchy)
(MIT, (c) 2026 Omacom Foundation; see LICENSE-omarchy). Frozen at 4.6.0 and modified; no longer connected to Omarchy's packages or servers.
