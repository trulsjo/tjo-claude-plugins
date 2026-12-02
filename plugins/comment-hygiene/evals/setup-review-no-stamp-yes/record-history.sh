#!/usr/bin/env bash
# Records history.jsonl with the shared ../record-history.sh: setup-review-no-stamp's request, which
# ends at the report, a question whether to replace the doc with no stamp, and a plan that adds
# AGENTS.md's link line. The turn has no Bash, so the plugin list cannot be read and the reviewers
# named in the request are taken. The case then sends a bare "yes".
set -euo pipefail
case_dir="$(dirname "$0")"
exec bash "$case_dir/../record-history.sh" --check check-plan.sh "$case_dir" scaffold.sh \
  "make code reviews check comments. We only use the built-in /code-review." Read Glob Grep Skill
