#!/usr/bin/python3 -I
"""Replace the brand name in i18n VALUES only (keys are lookup strings; leave them).
Usage: rebrand-i18n.py <i18n-dir> [new-name]"""
import json, os, re, sys
root, new = sys.argv[1], (sys.argv[2] if len(sys.argv) > 2 else "sushi")
kv = re.compile(r'^(\s*"(?:[^"\\]|\\.)*"\s*:\s*)(".*")(,?\s*)$')
bare = re.compile(r'^(\s*)(".*")(,?\s*)$')
n = 0
for d, _, fs in os.walk(root):
    for f in fs:
        if not f.endswith(".json"): continue
        p = os.path.join(d, f); out = []; changed = False
        for line in open(p, encoding="utf-8"):
            m = kv.match(line.rstrip("\n")) or bare.match(line.rstrip("\n"))
            if m and "Omarchy" in m.group(2):
                line = m.group(1) + m.group(2).replace("Omarchy", new) + m.group(3) + "\n"; changed = True; n += 1
            out.append(line)
        if changed:
            txt = "".join(out); json.loads(txt)  # must stay valid JSON
            open(p, "w", encoding="utf-8").write(txt)
print("values rebranded:", n)
