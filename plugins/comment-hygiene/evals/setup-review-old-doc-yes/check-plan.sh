#!/usr/bin/env bash
# The same check as setup-review-no-doc-yes: the take ends at a plan that runs
# adopt-comment-standard first, then adds AGENTS.md's link line, and asks.
# Usage: check-plan.sh <history.jsonl>
set -euo pipefail
exec bash "$(dirname "$0")/../setup-review-no-doc-yes/check-plan.sh" "$@"
