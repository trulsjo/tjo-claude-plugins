#!/usr/bin/env bash
# setup-review-missing-plan's repo after "yes, and create REVIEW.md": CONTRIBUTING.md holds the
# link line under its heading and REVIEW.md was created with it, as setup-review-missing-named
# checks. AGENTS.md and CODING_STANDARDS.md are still missing.
set -euo pipefail
bash "$(dirname "$0")/../setup-review-missing-plan/scaffold.sh"
cat > CONTRIBUTING.md <<'MD'
# Contributing

## Coding standards

- Format with Prettier before you commit.
- Comments: follow [docs/agents/comment-standards.md](docs/agents/comment-standards.md), the coding standard for code comments (say what, not how; what to keep, delete, refactor or move to an ADR).

## Releases

Tag the release on main.
MD
cat > REVIEW.md <<'MD'
## Coding standards

- Comments: follow [docs/agents/comment-standards.md](docs/agents/comment-standards.md), the coding standard for code comments (say what, not how; what to keep, delete, refactor or move to an ADR).
MD
