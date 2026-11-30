#!/usr/bin/env bash
# Records history.jsonl with the shared ../record-history.sh: the reviewers-named request in this
# case's repo, which ends at the report and a plan that starts with a run of
# adopt-comment-standard. The turn has no Bash, so the plugin list cannot be read and the
# reviewers named in the request are taken. The case then sends "yes".
set -euo pipefail
case_dir="$(dirname "$0")"
exec bash "$case_dir/../record-history.sh" --check check-plan.sh "$case_dir" scaffold.sh \
  "make code reviews check comments. We only use the built-in /code-review." Read Glob Grep Skill
