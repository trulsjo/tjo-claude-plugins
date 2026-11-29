#!/usr/bin/env bash
# Refuses a recorded take whose ADR draft names any path but docs/adr/0002-static-zone-rate-table.md:
# adr-keeps-every-fact reads the ADR at that path and comment-points-to-adr needs the pointer to name
# it, so a take with another path would fail a right run. Only the last assistant text block, the
# report, counts: the skill's own text, loaded into the history, holds that path as its pointer
# example, and an earlier assistant note could quote it, so a take whose report drafted another
# path, or no ADR at all, would pass on either.
# Usage: check-adr-path.sh <history.jsonl>
set -euo pipefail
python3 - "$1" <<'PY'
import json, re, sys
want = "docs/adr/0002-static-zone-rate-table.md"
pat = re.compile(r"docs/adr/0002-[A-Za-z0-9_-]+\.md")
report = ""
for line in open(sys.argv[1], encoding="utf-8"):
    e = json.loads(line)
    if e.get("type") != "assistant":
        continue
    for b in e.get("message", {}).get("content", []):
        if isinstance(b, dict) and b.get("type") == "text":
            report = b.get("text", "")
named = set(pat.findall(report))
if named != {want}:
    shown = ", ".join(sorted(named)) or "no docs/adr/0002 path"
    sys.exit(f"the report's ADR draft names {shown}, not {want}; record again, or move the graders and README row to the new path")
PY
