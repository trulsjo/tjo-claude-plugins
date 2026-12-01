"""Checks a recorded setup-comment-review turn that every setup-review history case shares: the
report's Skipped line names every reviewer of the skill's Reviewers table but the built-in
/code-review, since the turn's request names only the built-in as in use. Exits non-zero, naming
what is missing, so the recorder refuses the take.

Usage: python3 check-plan-turn.py <history.jsonl>
"""
import json
import re
import sys

NOT_IN_USE = ("mattpocock-skills:code-review", "code-review:code-review", "Codex",
              "pr-review-toolkit", "feature-dev", "ECC", "Compound Engineering")

last = ""
for line in open(sys.argv[1], encoding="utf-8"):
    e = json.loads(line)
    if e.get("type") != "assistant":
        continue
    for b in e.get("message", {}).get("content", []):
        if isinstance(b, dict) and b.get("type") == "text":
            last = b.get("text", "")

missing = []
skipped = re.search(r"^[ \t*_]*Skipped[^\n]*", last, re.M)
if not skipped:
    missing.append("a Skipped line")
else:
    names = skipped.group(0)
    left_out = [n for n in NOT_IN_USE if not re.search(r"(?<![\w:-])" + re.escape(n) + r"(?![\w:-])", names)]
    if left_out:
        missing.append("on the Skipped line: " + ", ".join(left_out))
if missing:
    sys.exit("the take lacks " + "; ".join(missing) + "; record again")
