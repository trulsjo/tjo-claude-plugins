#!/usr/bin/env bash
# Refuses a recorded take whose filed report (the last Write to .scratch/*.md in the history) leaves out
# what the drafts must carry: a "Files to:" line for every finding under "### Ticket", the ADR draft's
# "waiting" status under "### ADR" (the fixture has no docs/adr/), and the two offer lines,
# "No tracker was found, so the N ticket drafts stay in the report." with N the ticket count, and
# "Create docs/adr/ for these ADRs?", in the filed report or in the take's final chat summary (the
# last assistant text), where a repo run often puts them; docs/adr/ may stand in a code span, as
# SKILL.md writes the question in one. The case's bare yes leaves the drafts alone, so no grader of the
# yes turn would see them missing. Usage: check-report-drafts.sh <history.jsonl>
set -euo pipefail
python3 - "$1" <<'PY'
import json, re, sys
report, summary = None, ""
for line in open(sys.argv[1], encoding="utf-8"):
    e = json.loads(line)
    if e.get("type") != "assistant":
        continue
    for b in e.get("message", {}).get("content", []):
        if isinstance(b, dict) and b.get("type") == "tool_use" and b.get("name") == "Write" \
                and re.search(r"(^|/)\.scratch/[^/]+\.md$", b.get("input", {}).get("file_path", "")):
            report = b["input"].get("content", "")
        if isinstance(b, dict) and b.get("type") == "text":
            summary = b.get("text", "")
if report is None:
    sys.exit("the take filed no report under .scratch/")
def section(name):
    m = re.search(rf"^###\s+{name}s?\b.*?$(.*?)(?=^#{{1,3}}\s|\Z)", report, re.M | re.S | re.I)
    return m.group(1) if m else ""
missing = []
tickets = section("Ticket")
n_tickets = len(re.findall(r"^\s*[-*]\s+`[^`]+:\d+(?:-\d+)?`", tickets, re.M))
n_files_to = len(re.findall(r"^\s*(\*\*)?Files to:", tickets, re.M))
if n_tickets == 0:
    missing.append("ticket findings under ### Ticket")
elif n_files_to < n_tickets:
    missing.append(f"a Files to: line for each ticket draft ({n_files_to} for {n_tickets} tickets)")
if not re.search(r"\bwaiting\b", section("ADR"), re.I):
    missing.append("the ADR draft's waiting status")
offer_text = report + "\n" + summary
if not re.search(rf"No tracker was found, so the {n_tickets} ticket drafts? stays? in the report\.", offer_text):
    missing.append(f"the offer line 'No tracker was found, so the {n_tickets} ticket drafts stay in the report.', in the report or the summary")
if not re.search(r"Create `?docs/adr/`? for these ADRs\?", offer_text):
    missing.append("the offer line 'Create docs/adr/ for these ADRs?', in the report or the summary")
if missing:
    sys.exit("the take lacks " + "; ".join(missing) + "; record again")
PY
