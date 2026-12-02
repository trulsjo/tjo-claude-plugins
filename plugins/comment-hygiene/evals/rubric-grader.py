"""Writes a regex grader that passes only when docs/agents/comment-standards.md is the stamp line,
a blank line, the whole of rubric.md copied verbatim, a blank line and `## Local rules`.

Usage: python3 rubric-grader.py <grader.md>...
Run it again after changing rubric.md; a grader written from an older rubric fails a right run.
"""
import pathlib
import re
import sys

rubric_path = pathlib.Path(__file__).resolve().parent.parent / "rubric.md"
rubric = rubric_path.read_text(encoding="utf-8").replace("\r\n", "\n").rstrip("\n")
body = r"\r?\n".join(re.sub(r"([\\^$.*+?()\[\]{}|/])", r"\\\1", line) for line in rubric.split("\n"))
# The eval's frontmatter reader ends the frontmatter at the first "---", also one inside the
# pattern, as in the rubric's table rule.
body = re.sub(r"-{3,}", lambda m: "-{%d}" % len(m.group()), body)
pattern = r"^[^\n]*\r?\n\r?\n" + body + r"\r?\n\r?\n## Local rules(\r?\n|$)"
grader = (
    "---\n"
    "type: regex\n"
    "target: {source: file, path: docs/agents/comment-standards.md}\n"
    "pattern: '" + pattern.replace("'", "''") + "'\n"
    "---\n"
)
for out in sys.argv[1:]:
    pathlib.Path(out).write_text(grader, encoding="utf-8", newline="\n")
