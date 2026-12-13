#!/bin/bash
# Smoke test for sushi-theme-check / sushi-theme-new (offline, touches no live state).
# Usage: system/tests/theme-check.sh   (needs SUSHI_PATH, default /usr/local/share/desktop)
set -u
export SUSHI_PATH="${SUSHI_PATH:-/usr/local/share/desktop}"
export PATH="$(cd "$(dirname "$0")/../.." && pwd)/desktop/bin:$SUSHI_PATH/bin:$PATH"
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
fail=0
t() { local want="$1" label="$2"; shift 2; "$@" >/dev/null 2>&1; local rc=$?; if [[ $rc == "$want" ]]; then echo "ok   $label"; else echo "FAIL $label (rc=$rc, want $want)"; fail=1; fi; }

good="$SUSHI_PATH/themes/tokyo-night/colors.toml"
t 0 "tokyo-night passes" sushi-theme-check tokyo-night
t 0 "good palette file passes" sushi-theme-check "$good"
sed 's/^red = .*/red = "#zz"/' "$good" >"$tmp/bad-hex.toml"
t 1 "invalid hex fails" sushi-theme-check "$tmp/bad-hex.toml"
sed '/^cyan = /d' "$good" >"$tmp/missing.toml"
t 1 "missing base colour fails" sushi-theme-check "$tmp/missing.toml"
t 1 "unknown theme fails" sushi-theme-check no-such-theme-xyz
HOME="$tmp" t 0 "theme new --from copies and validates" sushi-theme-new smoke --from tokyo-night
[[ -f $tmp/.config/sushi/themes/smoke/colors.toml ]] && echo "ok   scaffold has colors.toml" || { echo "FAIL scaffold colors.toml"; fail=1; }
HOME="$tmp" t 1 "theme new refuses an existing name" sushi-theme-new smoke --from tokyo-night
t 0 "sushi passes" sushi-theme-check sushi
[[ $(sushi-theme-default) == "Sushi" ]] && echo "ok   sushi is the default theme" || { echo "FAIL default theme is not sushi"; fail=1; }
cmp -s "$SUSHI_PATH/themes/sushi/colors.toml" "$good" && echo "ok   sushi palette equals tokyo-night" || { echo "FAIL sushi palette differs from tokyo-night"; fail=1; }
exit $fail
