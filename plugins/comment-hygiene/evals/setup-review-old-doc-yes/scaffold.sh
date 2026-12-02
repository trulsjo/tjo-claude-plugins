#!/usr/bin/env bash
# adopt-newer-version's repo (a doc stamped 0.0.1 with local rules, linked from CLAUDE.md) plus an
# AGENTS.md with no `## Code Review Rules` heading.
set -euo pipefail
bash "$(dirname "$0")/../adopt-newer-version/scaffold.sh"
cat > AGENTS.md <<'EOF'
# Agent notes

Run `npm test` before you push.

## Pull requests

- Keep each pull request to one change.
EOF
