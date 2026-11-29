#!/usr/bin/env bash
# Refuses a recorded take unless its report drafts the ADR at docs/adr/0002-static-zone-rate-table.md:
# adr-keeps-every-fact reads the ADR at that path and comment-points-to-adr needs the pointer to name
# it, so a take with another path, or no draft, would fail a right run. Only the last assistant text
# block, the report, counts: the skill's own text, loaded into the history, holds that path as its
# pointer example, and an earlier assistant note could quote it. The report must name no other 0002
# path, and must hold a draft entry: a line naming the path, then (after blank lines alone) a fenced
# block with a "# " title line, then at least one non-blank line holding, among the lines after the
# title, the six facts adr-keeps-every-fact checks. A pointer line alone, with no draft under it, is
# no draft, and neither is a title that names the facts over no decision text.
# Usage: check-adr-path.sh <history.jsonl>
set -euo pipefail
python3 - "$1" <<'PY'
import json, re, sys
want = "docs/adr/0002-static-zone-rate-table.md"
facts = ["static", "zone", "rate api", "two seconds", "checkout", "once a year"]
pat = re.compile(r"docs/adr/0002-[A-Za-z0-9_-]+\.md")
report = ""
for line in open(sys.argv[1], encoding="utf-8"):
    e = json.loads(line)
    if e.get("type") != "assistant":
        continue
    for b in e.get("message", {}).get("content", []):
        if isinstance(b, dict) and b.get("type") == "text":
            report = b.get("text", "")
fail = lambda why: sys.exit(f"{why}; record again, or move the graders and README row to the new path")
named = set(pat.findall(report))
if named != {want}:
    fail(f"the report names {', '.join(sorted(named)) or 'no docs/adr/0002 path'}, not {want} alone")
def draft_body(lines, i):
    """The fenced block after line i, past blank lines alone, or None."""
    j = i + 1
    while j < len(lines) and not lines[j].strip():
        j += 1
    if j >= len(lines) or not lines[j].strip().startswith("```"):
        return None
    body = []
    for l in lines[j + 1:]:
        if l.strip().startswith("```"):
            return body
        body.append(l)
    return None
lines = report.splitlines()
for i, l in enumerate(lines):
    if want not in l:
        continue
    body = draft_body(lines, i)
    if body is None:
        continue
    title = next((k for k, b in enumerate(body) if b.strip().startswith("# ")), None)
    if title is None:
        continue
    after = [b for b in body[title + 1:] if b.strip()]
    text = "\n".join(after).lower()
    if after and all(f in text for f in facts):
        sys.exit(0)
fail(f"the report has no draft entry for {want}: a line naming it, then a fenced block with a title and, below it, all of {', '.join(facts)}")
PY
