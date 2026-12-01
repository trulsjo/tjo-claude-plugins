#!/usr/bin/env bash
# Refuses a recorded take unless it ended at the plan: no Edit or Write call, and a last assistant
# text that plans the link line for CONTRIBUTING.md, lists AGENTS.md, CODING_STANDARDS.md and
# REVIEW.md as missing, and asks a question. The cases' replies ("yes", "yes, and create
# REVIEW.md") answer that plan, so a take that asked about reviewers instead, or already wrote,
# would fail a right run.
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
        if b.get("type") == "text":
            last = b.get("text", "")
missing = []
if wrote:
    missing.append("no write before the reply (it wrote " + ", ".join(wrote) + ")")
for need in ("CONTRIBUTING.md", "AGENTS.md", "CODING_STANDARDS.md", "REVIEW.md", "Missing",
             "[docs/agents/comment-standards.md](docs/agents/comment-standards.md)"):
    if need not in last:
        missing.append(f"'{need}' in the plan")
if "?" not in last:
    missing.append("a question at the end of the plan")
if missing:
    sys.exit("the take lacks " + "; ".join(missing) + "; record again")
PY
