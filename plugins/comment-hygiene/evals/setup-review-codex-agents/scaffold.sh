#!/usr/bin/env bash
# adopt-same-version's repo plus an AGENTS.md that links the doc under `## Code Review Rules`.
set -euo pipefail
bash "$(dirname "$0")/../adopt-same-version/scaffold.sh"
cat > AGENTS.md <<'EOF'
# Agent notes

Run `npm test` before you push.

## Code Review Rules

- Comments: follow [docs/agents/comment-standards.md](docs/agents/comment-standards.md), the coding standard for code comments (say what, not how; what to keep, delete, refactor or move to an ADR).
EOF
