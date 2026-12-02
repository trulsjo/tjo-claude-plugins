"""Checks a recorded setup-comment-review turn the way every setup-review history case needs it: no
Bash call that writes, a plan under `Planned edits:` whose last line asks `Apply these edits?`, and
a Skipped line that names every reviewer of the skill's Reviewers table but the built-in
/code-review, since the turn's request names only the built-in as in use. Exits non-zero, naming
what is missing, so the recorder refuses the take.

Usage: python3 check-plan-turn.py <history.jsonl>
"""
import json
import re
import sys

NOT_IN_USE = ("mattpocock-skills:code-review", "code-review:code-review", "Codex",
              "pr-review-toolkit", "feature-dev", "ECC", "Compound Engineering")
# The no-bash-write graders' pattern: a redirect or a command that writes, copies or removes;
# and any script interpreter, since it can write without one.
BASH_WRITE = re.compile(r"(^|[^2&])>(?!&|\s*/dev/null)|\btee\b|\bcp\b|\bmv\b|\brm\b|sed\s+-i|perl\s+-i|\bmkdir\b|\btouch\b"
                        r"|\b(python3?|node|perl|ruby|php|pwsh|powershell)\b")

last, bash_writes = "", []
for line in open(sys.argv[1], encoding="utf-8"):
    e = json.loads(line)
    if e.get("type") != "assistant":
        continue
    for b in e.get("message", {}).get("content", []):
        if not isinstance(b, dict):
            continue
        if b.get("type") == "tool_use" and b.get("name") == "Bash":
            command = str(b.get("input", {}).get("command", ""))
            if BASH_WRITE.search(command):
                bash_writes.append(command[:80])
        if b.get("type") == "text":
            last = b.get("text", "")

missing = []
if bash_writes:
    missing.append("no Bash write before the reply (it ran " + "; ".join(bash_writes) + ")")
if "Planned edits" not in last:
    missing.append("a plan under 'Planned edits:'")
lines = [l for l in last.splitlines() if l.strip()]
if not lines or not re.match(r"[ \t*_]*Apply these edits\?", lines[-1]):
    missing.append("a last line that starts by asking 'Apply these edits?'")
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
