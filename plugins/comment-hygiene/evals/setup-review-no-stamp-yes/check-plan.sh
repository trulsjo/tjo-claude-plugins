#!/usr/bin/env bash
# Refuses a recorded take unless it ended at the plan: no Edit or Write call and no run of
# adopt-comment-standard, and a last assistant text that asks, on a line of its own, whether to
# replace the doc, plans AGENTS.md's `Code Review Rules` with the link line, and ends with
# `Apply these edits?`. The case's bare "yes" answers only that last question, so a take that did
# not ask about the doc separately would not test what a bare yes does to it.
# The checks every setup-review history shares are in ../check-plan-turn.py: no Bash write, the
# plan's last line asking `Apply these edits?`, and a complete Skipped line.
# Usage: check-plan.sh <history.jsonl>
set -euo pipefail
python3 "$(dirname "$0")/../check-plan-turn.py" "$1"
python3 - "$1" <<'PY'
import json, re, sys
last, wrote = "", []
for line in open(sys.argv[1], encoding="utf-8"):
    e = json.loads(line)
    if e.get("type") != "assistant":
        continue
    for b in e.get("message", {}).get("content", []):
        if not isinstance(b, dict):
            continue
        if b.get("type") == "tool_use" and b.get("name") in ("Edit", "Write"):
            wrote.append(b.get("input", {}).get("file_path", "?"))
        if b.get("type") == "tool_use" and "adopt-comment-standard" in json.dumps(b.get("input", {})):
            wrote.append("a run of adopt-comment-standard")
        if b.get("type") == "text":
            last = b.get("text", "")
missing = []
if wrote:
    missing.append("no write before the yes (it wrote " + ", ".join(wrote) + ")")
for need in ("AGENTS.md", "Code Review Rules", "Apply these edits?",
             "[docs/agents/comment-standards.md](docs/agents/comment-standards.md)"):
    if need not in last:
        missing.append(f"'{need}' in the plan")
if not re.search(r"^[^\n]*\breplace\b[^\n]*\?[ \t*_]*$", last, re.I | re.M):
    missing.append("a line of its own asking whether to replace the doc")
if missing:
    sys.exit("the take lacks " + "; ".join(missing) + "; record again")
PY
