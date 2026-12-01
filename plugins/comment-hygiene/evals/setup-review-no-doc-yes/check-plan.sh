#!/usr/bin/env bash
# Refuses a recorded take unless it ended at the plan: no Edit or Write call and no run of
# adopt-comment-standard, and a last assistant text that names adopt-comment-standard before
# AGENTS.md's `Code Review Rules`, holds the link line, and asks a question. The case's "yes"
# applies whatever that plan says, so a take that wrote, or left adopt-comment-standard out of the
# plan, would fail a right run.
# The checks every setup-review history shares, such as a complete Skipped line, are in
# ../check-plan-turn.py.
# Usage: check-plan.sh <history.jsonl>
set -euo pipefail
python3 "$(dirname "$0")/../check-plan-turn.py" "$1"
python3 - "$1" <<'PY'
import json, sys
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
for need in ("adopt-comment-standard", "AGENTS.md", "Code Review Rules",
             "[docs/agents/comment-standards.md](docs/agents/comment-standards.md)"):
    if need not in last:
        missing.append(f"'{need}' in the plan")
if "adopt-comment-standard" in last and "Code Review Rules" in last \
        and last.index("adopt-comment-standard") > last.index("Code Review Rules"):
    missing.append("adopt-comment-standard before the AGENTS.md edit")
if "?" not in last:
    missing.append("a question at the end of the plan")
if missing:
    sys.exit("the take lacks " + "; ".join(missing) + "; record again")
PY
