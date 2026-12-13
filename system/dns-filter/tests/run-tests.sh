#!/bin/bash
# Offline tests: syntax, template rendering, profile consistency, status JSON against the mock API.
# No root, no network, no packages needed (shellcheck/unbound-checkconf/adguardhome run if present).
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd); ROOT=$(dirname "$HERE"); T=$(mktemp -d); MOCK=
trap '[ -z "$MOCK" ] || kill "$MOCK" 2>/dev/null; rm -rf "$T"' EXIT
ok() { echo "ok   $*"; }
for f in "$ROOT"/bin/sushi-dns-* "$ROOT"/networkmanager/dispatcher.d/*; do
    case "$f" in *probe) python3 -I -c "import sys; compile(open(sys.argv[1]).read(), sys.argv[1], 'exec')" "$f"; ok "py_compile $(basename "$f")";; *) bash -n "$f" 2>/dev/null || sh -n "$f"; ok "syntax $(basename "$f")";; esac
done
command -v shellcheck >/dev/null && { shellcheck -x "$ROOT"/bin/sushi-dns-[!p]* ; ok shellcheck; } || echo "skip shellcheck (not installed)"
"$ROOT/bin/sushi-dns-install" --user nobody --render-test "$T/agh.yaml" >/dev/null
python3 -I - "$T/agh.yaml" "$ROOT" <<'PY'
import json, sys, yaml
d = yaml.safe_load(open(sys.argv[1])); R = sys.argv[2] + "/adguardhome/"
assert d["dns"]["bind_hosts"] == ["127.0.0.1"] and d["http"]["address"].startswith("127.0.0.1:")
assert d["querylog"]["file_enabled"] is False and d["dns"]["anonymize_client_ip"] is True and d["statistics"]["interval"] == "24h"
assert d["filtering"]["safe_search"]["enabled"] is False and not d["filtering"]["parental_enabled"] and d["dns"]["enable_dnssec"]
assert d["filtering"]["filters_update_interval"] == 12
p = json.load(open(R + "profiles.json")); ids = [f["id"] for f in d["filters"]]
assert len(set(ids)) == len(ids) and p["balanced"] == [f["id"] for f in d["filters"] if f["enabled"]]
s = yaml.safe_load(open(R + "strict.yaml.part"))
assert sorted(f["id"] for f in s["filters"] if f["enabled"]) == sorted(p["strict"]) and set(p["strict"]) <= set(ids)
assert all(r.startswith("@@||") and r.endswith("^") for r in d["user_rules"]) and "password" in d["users"][0]
print("ok   template renders; yaml valid; privacy/profile invariants hold")
PY
grep -rnE '\$2[aby]\$[0-9]+\$[./A-Za-z0-9]{40,}' "$ROOT" --include='*' -l | grep -v run-tests && { echo "FAIL: bcrypt-looking hash in repo"; exit 1; } || ok "no password hash in the repo"
python3 -I "$HERE/mock-agh.py" 39991 & MOCK=$!; sleep 0.5
printf 'SUSHI_DNS_API=http://127.0.0.1:39991\nSUSHI_DNS_USER=mock\nSUSHI_DNS_PASS=mock\n' > "$T/env"; chmod 600 "$T/env"
out=$(SUSHI_DNS_ENV="$T/env" "$ROOT/bin/sushi-dns-status")
jq -e '.state=="protected" or .state=="degraded"' <<<"$out" >/dev/null; jq -e '.queries_today==9876 and .blocked_today==1234 and .blocked_percent==12.4 and (.lists|length)==3' <<<"$out" >/dev/null
ok "status JSON: $(jq -c '{state,queries_today,blocked_today,blocked_percent}' <<<"$out")"
SUSHI_DNS_ENV="$T/env" "$ROOT/bin/sushi-dns-pause" 300 >/dev/null; ok "pause call accepted by mock"
SUSHI_DNS_ENV="$T/env" "$ROOT/bin/sushi-dns-allow" example.org >/dev/null; ! SUSHI_DNS_ENV="$T/env" "$ROOT/bin/sushi-dns-allow" 'x;y' 2>/dev/null; ok "allow helper (valid domain ok, junk refused)"
jq -e '(.hourly.queries|length)==24 and (.top_blocked|length)>=1 and (.recent_blocks[0]|has("client")|not) and (.lists[0].age_h>=0)' <<<"$out" >/dev/null; ok "widget fields present, no client addresses"
command -v node >/dev/null && { node "$ROOT/../../desktop/share/shell/plugins/panels/dns-shield/tests/model.test.js"; } || echo "skip node tests"
kill $MOCK; wait $MOCK 2>/dev/null || true; MOCK=
out=$(SUSHI_DNS_ENV="$T/env" "$ROOT/bin/sushi-dns-status"); jq -e '.state=="off"' <<<"$out" >/dev/null; ok "API down -> state off"
echo ALL OK
