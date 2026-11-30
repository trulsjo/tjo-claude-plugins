#!/usr/bin/env bash
# setup-review-plan's repo with only CONTRIBUTING.md of the four files reviewers read: AGENTS.md,
# CODING_STANDARDS.md and REVIEW.md are missing.
set -euo pipefail
bash "$(dirname "$0")/../setup-review-plan/scaffold.sh"
rm AGENTS.md CODING_STANDARDS.md REVIEW.md
