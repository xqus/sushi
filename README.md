<h1 align="center">
  <img src="assets/logo/sushi-lockup.svg" alt="sushi" width="360">
</h1>

Self-contained Arch + Hyprland desktop, converted from Omarchy 4.6.0 (Dec 2026).
No dependency on Omarchy's packages, repo or servers.

- `desktop/share`  frozen desktop tree -> `/usr/local/share/desktop`
- `desktop/bin`    commands -> `/usr/local/bin`
- `desktop/systemd-user` user units
- `config/`        files for `~/.config` (and `bashrc`)
- `system/root` captured system files, `system/overlay` hand-made ones, `system/capture.sh` regenerates root
- `packages.txt`   explicitly installed packages at conversion time

Status: work in progress. Theme: tokyo-night. Rules: no secrets in this repo.

## Logo

The logo is a maki roll seen end-on, filled with a tiling layout: one big window and a stack of two.
It works on both light and dark backgrounds.

- `assets/logo/sushi-lockup.svg`  icon + wordmark
- `assets/logo/sushi-mark.svg`    icon only
- `assets/logo/png/`              PNG exports: icon at 16–1024 px, wordmark at 128/256/512 px high
- Tokyo Night wallpapers with the logo: `desktop/share/themes/tokyo-night/backgrounds/2-sushi-logo.webp` (flat), `1-sushi-alley.webp` and `0-sushi-blossom.webp` (default) (illustrated, generated with Higgsfield), plus the same two scenes without the logo: `3-alley.webp` and `4-blossom.webp`
- `assets/logo/concepts/`         the other four concepts that were considered

## Credits

The desktop tree under `desktop/` is derived from [Omarchy](https://github.com/omacom/omarchy)
(MIT, (c) 2026 Omacom Foundation; see LICENSE-omarchy). Frozen at 4.6.0 and modified; no longer connected to Omarchy's packages or servers.
