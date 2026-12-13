[ -r /usr/local/share/desktop/default/bash/env-bootstrap ] && . /usr/local/share/desktop/default/bash/env-bootstrap
# Compat: installed third-party apps (aether, voxtype, owe, ...) have the old
# variable name compiled in. Same value, kept until they are rebuilt (docs/compat.md).
export OMARCHY_PATH="$SUSHI_PATH"  # rename:keep
