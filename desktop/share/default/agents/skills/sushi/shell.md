# Sushi Shell: Bar, Widgets, and Idle

Read this before changing the status bar layout, notifications, built-in
widgets, or idle/lock behavior. Writing a new plugin or widget, or the QML of
a cloned one, follows the sushi-make-plugin skill.

The bar, dock, notification daemon, settings panel, and assorted overlays all
run inside a single long-running Quickshell process (logged in the journal as
`sushi-shell`). The `sushi-shell` command is its IPC client.

```
~/.config/sushi/shell.json             # User overrides: bar, plugins, idle
~/.config/sushi/plugins/<plugin-id>/   # User-owned shell plugins
$SUSHI_PATH/config/sushi/shell.json  # Canonical defaults
```

The shell hot-reloads `shell.json` on save — no restart needed for layout
changes. `idle.screensaver` and `idle.lock` are seconds since user idle began.

**Commands:** `sushi restart shell`, `sushi refresh shell`

## Bar Layout

Use the `sushi bar` group to move and manage widgets:

```bash
sushi bar position [top|bottom|left|right]
sushi bar background [opaque|glassy|none|cycle]
sushi bar move sushi.clock --section right
sushi bar put sushi.keyboard-layout --after sushi.clock   # Add a widget
sushi bar set sushi.clock format "dddd h:mm AP"             # A widget's own option (here a 12-hour clock)
sushi bar get sushi.clock format
sushi bar reset                                               # Back to the built-in bar
sushi toggle bar [on|off]                                     # Hide or show it (on hides)
```

For layout edits beyond what the commands cover, edit the bar configuration
in `~/.config/sushi/shell.json`; it hot-reloads on save.

`bar.layout` has five sections, in the order they run along the bar: `left`,
`centerBegin`, `center`, `centerEnd`, and `right`, plus `tray`, drawn inside
the tray's drawer. `center` is a box in the middle of the bar whose widgets
are centered as one group; `centerBegin` and `centerEnd` hang off its two
edges. Put a widget beside the clock in `centerBegin` or `centerEnd`, not in
`center`, or the clock moves off center.

## Dock

The dock shows on every workspace. As it comes (`first-app`), it is out while the workspace is empty and hidden until the pointer reaches its edge once the workspace has a window; `always` keeps it out and `hidden` keeps it hidden. `off` turns it off. Its pinned apps are desktop ids (`dock.pinned` in `shell.json`):

```bash
sushi dock position [top|bottom|left|right]
sushi dock visibility [always|first-app|hidden|off]
sushi dock pin sushi-files
sushi dock unpin sushi-files
sushi refresh dock                 # back to the default settings and pinned apps
```

## Customizing Built-In Plugins and Widgets

To customize a built-in bar widget, never edit `$SUSHI_PATH/shell/plugins/`.
Clone it into the user plugin directory instead:

```bash
sushi plugin clone sushi.workspaces
# Edit ~/.config/sushi/plugins/<username>.workspaces/; saved changes reload automatically.
```

Cloning switches the bar to the cloned copy (e.g. `<username>.workspaces`),
which is yours to edit and survives updates. Follow the sushi-make-plugin
skill for the QML you write in it.

Saving a file anywhere under `~/.config/sushi/plugins/` reloads plugin code
automatically. If a change somehow fails to apply, force a reload with
`sushi-shell shell reloadPlugins`.

## Idle and Lock

Set `idle.screensaver` and `idle.lock` in `~/.config/sushi/shell.json`,
in seconds since user idle began. Example: "lock after ten minutes" means
setting `idle.lock` to `600`.
