#!/usr/bin/env bash
# Records history.jsonl with the shared ../record-history.sh: the same first turn as
# setup-review-missing-yes, checked by that case's check-plan.sh. The case then sends "yes, and
# create REVIEW.md".
set -euo pipefail
case_dir="$(dirname "$0")"
exec bash "$case_dir/../record-history.sh" --check ../setup-review-missing-yes/check-plan.sh \
  "$case_dir" scaffold.sh \
  "make code reviews check comments. We only use the built-in /code-review." Read Glob Grep Skill
