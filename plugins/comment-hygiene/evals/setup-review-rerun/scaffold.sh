#!/usr/bin/env bash
# setup-review-plan's repo after the yes: AGENTS.md and CONTRIBUTING.md hold the link line under
# their headings, as setup-review-yes checks.
set -euo pipefail
bash "$(dirname "$0")/../setup-review-plan/scaffold.sh"
cat > AGENTS.md <<'EOF'
# Agent notes

Run `npm test` before you push.

## Pull requests

- Keep each pull request to one change.

## Code Review Rules

- Comments: follow [docs/agents/comment-standards.md](docs/agents/comment-standards.md), the coding standard for code comments (say what, not how; what to keep, delete, refactor or move to an ADR).
EOF
cat > CONTRIBUTING.md <<'EOF'
# Contributing

## Coding standards

- Format with Prettier before you commit.
- Comments: follow [docs/agents/comment-standards.md](docs/agents/comment-standards.md), the coding standard for code comments (say what, not how; what to keep, delete, refactor or move to an ADR).

## Releases

Tag the release on main.
EOF
