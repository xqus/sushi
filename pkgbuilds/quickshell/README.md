# quickshell (local build)

Sushi's own build of the Omarchy quickshell, adapted from
[omacom/omarchy-pkgs](https://github.com/omacom/omarchy-pkgs/tree/master/pkgbuilds/quickshell) (MIT).
Pinned commit `2b4501a` (upstream 0.3.2 + 7 bugfixes) plus three patches:

- `load_qtquick_611.patch`: Qt 6.11+ load fix (opt-in per config via `//@ pragma SushiLoadPatch`;
  PKGBUILD renames the pragma from `OmarchyLoadPatch`, otherwise shell.qml's pragma is ignored with a warning).
- `quickshell-layershell-cursor.patch`: `WlrLayershell.cursorShape` (not upstream; used, guarded, by the cover QML).
- `quickshell-async-powerprofiles.patch`: PowerProfiles activation does not block startup on D-Bus.

Version `0.3.2.r7.g2b4501a-18.1` sorts above the installed `-15`, so `pacman -U` is an upgrade.
The pkg is the same name as the repo one (extra has 0.3.2-1, built against Qt 6.12.0, which warns
"likely to cause crashes" on 6.12.1 and has neither patch).

## Build (does not install)

    mkdir -p ~/.cache/sushi-build/quickshell/build && cp PKGBUILD *.patch *.hook ~/.cache/sushi-build/quickshell/build/
    cd ~/.cache/sushi-build/quickshell/build && makepkg -s -C -f     # ~4 min

## Install (run later, by hand)

    snapshot first (timeshift/snapper/btrfs, whatever the machine uses)
    sudo pacman -U ~/.cache/sushi-build/staged/quickshell-0.3.2.r7.g2b4501a-18.1-x86_64.pkg.tar.zst
    sushi-restart-shell

`IgnorePkg = quickshell` in /etc/pacman.conf keeps `pacman -Syu` from replacing it with extra's build:
leave it in place (add a comment `# local build in sushi/pkgbuilds/quickshell`). `-U` ignores IgnorePkg.

## Rollback

    sudo pacman -U ~/.cache/sushi-build/quickshell/rollback/quickshell-0.3.2.r7.g2b4501a-15-x86_64.pkg.tar.zst
    sushi-restart-shell

(also still in /var/cache/pacman/pkg unless the cache is cleaned.)

## Qt bumps

`./rebuild-check.sh` (read-only) compares the Qt minor quickshell links against with the installed
qt6-declarative; exit 1 means rebuild. The package also ships a pacman hook
(`quickshell --private-check-compat` after qt6-base/qt6-wayland upgrades) that warns the same way.
