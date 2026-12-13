# Local PKGBUILDs

Packages Sushi builds itself instead of taking Omarchy's prebuilt binaries. The
recipes are adapted from https://github.com/omacom/omarchy-pkgs (MIT, copyright
David Heinemeier Hansson; each PKGBUILD keeps the attribution comment). Sources
are the projects' own GitHub release tags, pinned by sha256.

| dir | what |
|---|---|
| omasnap, omaview, gliff, owe, owe-lockfeed | omacom tags; cargo/cmake/meson builds |
| limine-mkinitcpio-hook, limine-snapper-sync | **boot-critical.** Omarchy recipe + upstream tag (GraalVM native build, gradle fetches deps at build time); pinned to the installed 1.41.0 / 1.33.1 on purpose |
| hyprland-preview-share-picker | upstream commit pin (WhySoBad) |
| kmscon (+kmscon-terminfo), intel-lpmd, ttf-ia-writer | Omarchy recipes kept: Arch extra is older (kmscon 10.1.0, intel-lpmd 0.1.0) or the AUR is (ttf-ia-writer 2018) |

## Rebuild / update

    cd pkgbuilds/<name>
    BUILDDIR=~/.cache/sushi-build/tree makepkg -si    # -s pulls build deps from the repos
    ./update-check.sh                                  # read-only: installed vs upstream tag

To update: bump `pkgver`, set `pkgrel=1`, run `updpkgsums`, check the diff with
the matching recipe in omarchy-pkgs, build, then `makepkg --printsrcinfo`.
cargo (gliff, share-picker) downloads crates at prepare time; that is the only
build-time network use. Do not commit `*.pkg.tar.*`, `src/` or `pkg/` (ignored).

## Notes

- These packages must not appear in `packages.txt` or `sushi-base.packages`
  (a plain pacman install would not find them); the list is `packages.local`.
- Install paths match the old Omarchy-built packages exactly.
- omasnap: the upstream `check()` smoke suite fails in this environment, so it
  is built with `--nocheck`.
- owe: upgrading it runs a pacman hook that `try-restart`s `owed.service`.
- gliff: keep the remote machines' gliff-server on a matching release (0.5 vs 0.4).
  The shell's remote-session plugin only looks for a running `gliff-server`
  process and its SSH_CONNECTION, so it is unaffected by the version.
- kmscon carries a patch ignoring DRM non-desktop connectors; intel-lpmd carries Omarchy's
  CPU tuning patches and its `.install` try-restarts `intel_lpmd.service` on upgrade.
- herdr and minecraft-launcher come from the AUR (`herdr-bin`, `minecraft-launcher`), listed in update-aur.list.
