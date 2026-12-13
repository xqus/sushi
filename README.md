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

Status: work in progress. Theme: sushi (the default, derived from tokyo-night). Rules: no secrets in this repo.

## Themes

A theme is a directory with a `colors.toml` palette and a `backgrounds/` folder; every app config is generated from it. Offline, no network:

```bash
sushi theme switch [<name>|--next|--prev] [--keep-background]   # fzf list with colour swatches, or by name
sushi theme new <name> [--from <theme>] [--palette <colors.toml>] [--switch]   # scaffold in ~/.config/sushi/themes/
sushi theme check <name>                                         # every template variable resolves, hex valid, backgrounds present
```

Key list and details: `desktop/share/default/agents/skills/sushi/theming.md`. Smoke test: `system/tests/theme-check.sh`.

## Logo

The logo is a maki roll seen end-on, filled with a tiling layout: one big window and a stack of two.
It works on both light and dark backgrounds.

- `assets/logo/sushi-lockup.svg`  icon + wordmark
- `assets/logo/sushi-mark.svg`    icon only
- `assets/logo/png/`              PNG exports: icon at 16–1024 px, wordmark at 128/256/512 px high
- Sushi (default theme, same palette as Tokyo Night) wallpapers with the logo: `desktop/share/themes/sushi/backgrounds/2-sushi-logo.webp` (flat), `1-sushi-alley.webp` and `0-sushi-blossom.webp` (default; also kept in `themes/tokyo-night/backgrounds/`) (illustrated, generated with Higgsfield), plus the same two scenes without the logo: `3-alley.webp` and `4-blossom.webp`
- `assets/logo/concepts/`         the other four concepts that were considered

## Credits

The desktop tree under `desktop/` is derived from [Omarchy](https://github.com/omacom/omarchy)
(MIT, (c) 2026 Omacom Foundation; see LICENSE-omarchy). Frozen at 4.6.0 and modified; no longer connected to Omarchy's packages or servers.
