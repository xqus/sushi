# Themes, Backgrounds, and Fonts

Read this before changing themes, backgrounds, fonts, theme colors, app icons, or the boot screen.
Making a new theme follows the sushi-make-theme skill.

## Theme Commands

```bash
sushi theme list              # Show available themes
sushi theme current           # Show current theme
sushi theme set <name>        # Apply theme ("Tokyo Night" and "tokyo-night" both work)
sushi theme bg next           # Cycle background
sushi theme bg set <path>     # Use any image or video as the background
sushi theme bg intro <enable|disable>  # Background intros
sushi theme install <url>     # Install from git repo
sushi theme switch [<name>|--next|--prev|--list] [--keep-background]  # terminal switcher
sushi theme new <name> [--from <theme>] [--palette <file>] [--switch]  # scaffold a theme
sushi theme check <name|colors.toml>  # validate a palette against every template
```

The default theme is `sushi` (a copy of `tokyo-night`'s palette under its own name,
with the sushi wallpapers). A new install starts on the theme `sushi-theme-default`
prints: the region's choice in `default/regions/<region>/theme`.

`sushi theme switch` with no arguments opens an fzf list (gum or a numbered list
as fallbacks) with a truecolor swatch per theme and the current one marked `*`.
`--keep-background` (also `sushi-theme-set --keep-background` or
`SUSHI_THEME_SKIP_BACKGROUND=1`) keeps the wallpaper; without it, reselecting the
current theme cycles to its next background. The switch prints what was reloaded
and which retint failed. Themes are read from `~/.config/sushi/themes/` and the
built-in tree; all of it works offline (only `theme install <git url>` and
`theme update` use the network, and only when you run them).

`sushi theme new` copies a `colors.toml` (from `--palette`, `--from`, or the
current theme), symlinks the source theme's backgrounds (it never downloads or
draws images), runs `sushi theme check`, and with `--switch` switches to it
(keeping the wallpaper). Then edit
`~/.config/sushi/themes/<name>/colors.toml` and run `sushi theme switch <name>`.

### colors.toml keys

| Key | Required | Notes |
| --- | --- | --- |
| `background`, `foreground` | yes | `#rrggbb` |
| `red` `green` `yellow` `blue` `magenta` `cyan` | yes | `#rrggbb` |
| `accent` | no | defaults to `blue` |
| `selection`, `muted` | no | derived when missing |
| `dark_background`, `darker_background`, `lighter_background` | no | derived from `background` |
| `dark_foreground`, `light_foreground`, `bright_foreground` | no | derived from `foreground` |
| `orange`, `brown` | no | from `yellow` / `orange` |
| `bright_red` `bright_green` `bright_yellow` `bright_blue` `bright_magenta` `bright_cyan` | no | `base` mixed 20% toward white |
| `mode` | no | `dark` or `light`; else guessed from `background` |
| `splash_accent`, `splash_foreground` | no | boot splash |

Templates may also use `{{ key_rgb }}` (r,g,b), `{{ key_strip }}` (no `#`),
`{{ mix a b 35% }}` and `{{ hypr_gradient ... }}`; `sushi theme check` verifies
every one resolves.

Additional user backgrounds for any theme (stock or custom) go in
`~/.config/sushi/backgrounds/<theme-slug>/`.

A theme installed from a git repo keeps everything but what runs code: its
`*.lua`, terminal configs, and `vscode.json` are regenerated from its
`colors.toml` instead, and named on stderr.

To change how Sushi themes an app for every theme, write the template rather
than the theme: `~/.config/sushi/themed/<config-name>.tpl` overrides the
built-in one. See `docs/theming.md` in the Sushi repo.

## Customizing a Stock Theme

Never edit stock themes under `/usr/local/share/desktop/themes/` — changes are lost
on update. Two safe options:

**Overlay (preferred for small tweaks):** create a user theme directory with
the SAME slug containing only the files you want to change. When the theme is
applied, the stock theme is copied first and your files win on top:

```bash
mkdir -p ~/.config/sushi/themes/catppuccin
cp /usr/local/share/desktop/themes/catppuccin/colors.toml ~/.config/sushi/themes/catppuccin/
# Edit the copied colors.toml, then re-apply:
sushi theme set catppuccin
```

**Fork:** copy the whole stock theme under a new name for a fully independent
variant:

```bash
cp -r /usr/local/share/desktop/themes/catppuccin ~/.config/sushi/themes/catppuccin-custom
# Edit ~/.config/sushi/themes/catppuccin-custom/, then:
sushi theme set catppuccin-custom
```

## Fonts

```bash
sushi font list               # Available fonts
sushi font current            # Current font
sushi font set <name>         # Change the monospace font used everywhere
sushi font cjk [jp|kr|sc|tc|hk|default]  # Glyph forms for Chinese, Japanese, and Korean text
```

`sushi font list` shows installed Nerd Fonts; a new one is a Nerd Font package added with `sushi pkg add`, then picked from the menu's Appearance > Font.

## App Icons

Icon sets are chosen apart from themes:

```bash
sushi icons list
sushi icons set <name>
sushi icons install <git-repo-url>
```

## Branding

The boot splash, its disk-unlock prompt and the login screen follow the theme's colors on their own. On Apple Silicon the disk-unlock prompt keeps Sushi's default look, and nothing themes it.

```bash
sushi branding about <image|text|reset> # The logo shown by About (sushi launch about)
sushi branding screensaver <image|text|reset>
```
