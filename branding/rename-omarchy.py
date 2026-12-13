#!/usr/bin/python3 -I
"""Rename what is left of "omarchy" to "sushi" -- names and contents.

Mapping (file/dir NAMES and file CONTENTS):  OMARCHY -> SUSHI, Omarchy -> Sushi,
omarchy -> sushi.  That covers command prefixes (omarchy-foo -> sushi-foo), shell
variables (omarchy_x, OMARCHY_PATH -> SUSHI_PATH), QML/shell module ids
(omarchy.clock -> sushi.clock), ~/.config/omarchy paths, /usr/lib/omarchy-splash,
initcpio hooks, units, desktop files, icons, i18n keys and the `omarchy` command
itself (-> `sushi`).

Left alone on purpose (see docs/compat.md):
  * every URL / hostname with omarchy.org (and the other omarchy.<tld> sites),
    omacom.io, github.com/omacom/omarchy..., 37signals;
  * README.md, LICENSE-omarchy and anything licence/attribution text
    (LICENSE*, COPYING*, NOTICE*, AUTHORS*, CREDITS*, ATTRIBUTION*);
  * assets/ and binary files (any NUL byte): only their NAMES change;
  * environment variables third-party binaries read: OMARCHY_OCR_LANGS,
    OMARCHY_THEME_SKIP_BACKGROUND, OMARCHY_SHELL_IPC_TIMEOUT, OMARCHY_LOOK_*,
    VOXTYPE_OMARCHY_*;
  * the compatibility layer itself (compat/, docs/compat.md) and this script;
  * config/claude/mods/ (belongs to another piece of work);
  * system/capture.sh (historical: lists the removed upstream package names) and
    system/deploy-sushi-rename.sh (one-shot live deployment, talks about the old names);
  * lines carrying the marker `# rename:keep`.

Modes
  rename-omarchy.py [--dry-run] [--root REPO]
      Repo mode (default).  Renames tracked paths with `git mv`, recreates
      symlinks with rewritten targets, rewrites text contents.  Idempotent: a
      second run finds nothing to do.
      --only renames   just the `git mv` step (commit it on its own so git sees
                       pure renames), then run again with --only contents
  rename-omarchy.py --tree PATH... [--exclude NAME]... [--names-only] [--dry-run]
      Live mode for files that are not in the repo (user config): the same
      mapping applied in place with os.rename / os.symlink.  PATH is a directory
      (walked, symlinks not followed; the directory itself is not renamed) or a
      single file (rewritten and renamed).  Names in --exclude (matched against
      every path component; .git is always excluded) are skipped.

The brand glyph is merged into the icon font (see merge_font()): the icon font
used to be family "omarchy"; after the rename its family is "sushi", so it must
also carry the sushi mark that used to live in a separate font of that name.
"""
import argparse, os, re, subprocess, sys

# ---------------------------------------------------------------- mapping ----
PROTECT = [re.compile(p) for p in (
    # hosts / URLs of upstream (and its country sites, mirrors, pkgs, logs, ntp)
    rb'(?:[A-Za-z0-9-]+\.)*omarchy\.(?:org|cn|com|se|tr|no|is|in|hu|gr|fr|fi|dk|ae|ph|pt|mx|kr|jp)'
    rb'(?![A-Za-z0-9_-])(?:[/:][^\s"\'<>)\]\\}`]*)?',
    rb'omacom/omarchy[A-Za-z0-9_.-]*',
    rb'omacom\.io[^\s"\'<>)\]\\}`]*',
    # environment variables third-party binaries read
    rb'OMARCHY_(?:OCR_LANGS|THEME_SKIP_BACKGROUND|SHELL_IPC_TIMEOUT|LOOK_[A-Z_]+)(?![A-Za-z0-9_])',
    rb'VOXTYPE_OMARCHY_[A-Z_]+',
    # paths that belong to the voxtype package (it ships the plugin copy)
    rb'voxtype/omarchy-plugin[A-Za-z0-9_./-]*',
    # any line that carries this marker is kept as is (e.g. the filter for
    # upstream package names in install.sh)
    rb'[^\n]*# rename:keep[^\n]*',
)]
ATTRIB = re.compile(r'^(LICENSE|COPYING|NOTICE|AUTHORS|CREDITS|ATTRIBUTION)', re.I)
# repo paths never touched (content and name)
SKIP_PREFIX = ('assets/', 'compat/', 'docs/compat.md', 'config/claude/mods/', '.git/')
SKIP_EXACT = {'README.md', 'LICENSE-omarchy', 'branding/rename-omarchy.py',
              'system/capture.sh',    # historical: names the removed upstream packages
              'system/deploy-sushi-rename.sh'}   # one-shot deployment, talks about the old names

def map_name(s):
    return s.replace('OMARCHY', 'SUSHI').replace('Omarchy', 'Sushi').replace('omarchy', 'sushi')

def map_bytes(b):
    held = []
    def hold(m):
        held.append(m.group(0)); return b'\x01P%d\x02' % (len(held) - 1)
    for p in PROTECT:
        b = p.sub(hold, b)
    b = b.replace(b'OMARCHY', b'SUSHI').replace(b'Omarchy', b'Sushi').replace(b'omarchy', b'sushi')
    b = re.sub(rb'\b([Aa])n (Sushi)', rb'\1 \2', b)          # "an Omarchy" -> "a Sushi"
    return re.sub(rb'\x01P(\d+)\x02', lambda m: held[int(m.group(1))], b)

def is_binary(b):
    return b'\0' in b

def skipped(rel):
    return (rel in SKIP_EXACT or rel.startswith(SKIP_PREFIX)
            or bool(ATTRIB.match(os.path.basename(rel))))

# ------------------------------------------------------------------- repo ----
def sh(*a, cwd=None):
    return subprocess.run(a, cwd=cwd, check=True, capture_output=True).stdout

def repo_mode(root, dry, only=None):
    os.chdir(root)
    files = [f.decode() for f in sh('git', 'ls-files', '-z').split(b'\0') if f]
    existing = set(files)
    # 1. renames (git mv) -------------------------------------------------
    moves = [(f, map_name(f)) for f in files if not skipped(f) and map_name(f) != f]
    for old, new in moves:
        if new in existing:
            sys.exit('collision: %s -> %s already exists' % (old, new))
    seen = set()
    for old, new in moves:
        if new in seen: sys.exit('collision between renames onto %s' % new)
        seen.add(new)
    print('renames: %d' % len(moves))
    if not dry and only != 'contents':
        for old, new in moves:
            os.makedirs(os.path.dirname(new) or '.', exist_ok=True)
            sh('git', 'mv', '--', old, new)
        for old, _ in moves:                      # drop emptied directories
            d = os.path.dirname(old)
            while d:
                try: os.rmdir(d)
                except OSError: break
                d = os.path.dirname(d)
    moved = dict(moves)
    files = [moved.get(f, f) for f in files]
    if only == 'renames':
        return
    # 2. symlinks and contents -------------------------------------------
    n_text = n_link = 0
    for f in files:
        if skipped(f): continue
        if os.path.islink(f):
            t = os.readlink(f); nt = map_bytes(t.encode()).decode()
            if nt != t:
                n_link += 1
                if not dry:
                    os.unlink(f); os.symlink(nt, f)
            continue
        if not os.path.isfile(f): continue
        b = open(f, 'rb').read()
        if is_binary(b): continue
        nb = map_bytes(b)
        if nb != b:
            n_text += 1
            if not dry:
                with open(f, 'r+b') as fh:         # in place: keeps mode
                    fh.seek(0); fh.write(nb); fh.truncate()
    print('symlink targets rewritten: %d, text files rewritten: %d' % (n_link, n_text))
    if not dry:
        sh('git', 'add', '-A', '--', '.')
        merge_font()

# ------------------------------------------------------------------- font ----
def merge_font():
    """Icon font: family omarchy -> sushi, and replace its U+E900 (the Omarchy
    logo) with the sushi mark from the separate brand font, so one font carries
    both.  The mark is rescaled to the icon font's 1024 em and shifted so that
    it sits in the same line box as before (brand font: ascent .85, descent .15;
    icon font: ascent 1.0, descent 0).  Idempotent: skipped once the family is
    already sushi.  The separate brand font file is removed from the repo by the
    maintainer after the merge (two fonts of one family would shadow each other)."""
    try:
        from fontTools.ttLib import TTFont
        from fontTools.pens.ttGlyphPen import TTGlyphPen
        from fontTools.pens.transformPen import TransformPen
    except ImportError:
        print('fontTools missing: icon font NOT merged'); return
    brand_path = 'system/overlay/usr/local/share/fonts/sushi/sushi.ttf'
    icons = [p for p in sh('git', 'ls-files', '-z').decode().split('\0')
             if p.endswith('/sushi.ttf') and p != brand_path and
             ('fonts/sushi/' in p)]
    if not icons: return
    brand = bg = None
    for p in icons:
        f = TTFont(p)
        if all(str(n) != 'omarchy' for n in f['name'].names):
            continue
        if brand is None:
            if not os.path.exists(brand_path):
                print('brand font missing: icon font NOT merged'); return
            brand = TTFont(brand_path); bg = brand.getBestCmap()[0xE900]
        for n in f['name'].names:
            if n.nameID in (1, 3, 4, 6, 16):
                s = str(n)
                if 'omarchy' in s.lower():
                    n.string = map_name(s) if n.nameID != 6 else 'sushi'
        scale = f['head'].unitsPerEm / brand['head'].unitsPerEm
        shift = -brand['hhea'].descent                 # brand units to lift the glyph by
        tgt = f.getBestCmap()[0xE900]
        pen = TTGlyphPen(None)
        brand.getGlyphSet()[bg].draw(TransformPen(pen, (scale, 0, 0, scale, 0, shift * scale)))
        glyph = pen.glyph()
        f['glyf'][tgt] = glyph
        glyph.recalcBounds(f['glyf'])
        f['hmtx'][tgt] = (round(brand['hmtx'][bg][0] * scale), glyph.xMin)
        f.save(p)
        sh('git', 'add', p)
        print('icon font merged:', p)

# ------------------------------------------------------------------- tree ----
def tree_mode(tops, excludes, dry, names_only=False):
    """In-place rename/rewrite of live files that are not in the repo."""
    excludes = set(excludes) | {'.git'}
    n = 0
    def rewrite_file(p):
        nonlocal n
        if os.path.islink(p):
            t = os.readlink(p); nt = map_bytes(t.encode()).decode()
            if nt != t:
                n += 1
                if not dry: os.unlink(p); os.symlink(nt, p)
        elif os.path.isfile(p) and not names_only:
            try: b = open(p, 'rb').read()
            except OSError: return
            if not is_binary(b):
                nb = map_bytes(b)
                if nb != b:
                    n += 1
                    if not dry:
                        with open(p, 'r+b') as fh:
                            fh.seek(0); fh.write(nb); fh.truncate()
    def rename(d, name):
        nonlocal n
        nn = map_name(name)
        if nn != name:
            src, dst = os.path.join(d, name), os.path.join(d, nn)
            if os.path.lexists(dst):
                print('collision, left in place: %s' % src); return
            n += 1
            if not dry: os.rename(src, dst)
    for top in tops:
        top = top.rstrip('/') or '/'
        if os.path.isdir(top) and not os.path.islink(top):
            for d, dirs, fs in os.walk(top, topdown=False, followlinks=False):
                if set(os.path.relpath(d, top).split(os.sep)) & excludes:
                    continue
                for name in fs + [x for x in dirs if os.path.islink(os.path.join(d, x))]:
                    if name not in excludes: rewrite_file(os.path.join(d, name))
                for name in fs + dirs:
                    if name not in excludes: rename(d, name)
            # the top itself is renamed by the caller (it may be a link)
        else:
            rewrite_file(top)
            rename(os.path.dirname(top) or '.', os.path.basename(top))
    print('tree changes: %d' % n)

if __name__ == '__main__':
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    ap.add_argument('--root', default=os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
    ap.add_argument('--tree', action='append'); ap.add_argument('--exclude', action='append', default=[])
    ap.add_argument('--names-only', action='store_true', help='tree mode: rename and fix symlinks, leave contents')
    ap.add_argument('--dry-run', action='store_true')
    ap.add_argument('--only', choices=('renames', 'contents'),
                    help='do just the git mv step (commit it) or just the content step')
    a = ap.parse_args()
    if a.tree: tree_mode(a.tree, a.exclude, a.dry_run, a.names_only)
    else: repo_mode(os.path.abspath(a.root), a.dry_run, a.only)
