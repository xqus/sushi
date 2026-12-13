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
```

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

`sushi font list` shows installed Nerd Fonts; a new one comes from the menu's Install > Style > Font, or `sushi install font <display-name> <package> <family>`.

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
