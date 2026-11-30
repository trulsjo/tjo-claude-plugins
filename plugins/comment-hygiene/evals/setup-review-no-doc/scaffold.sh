#!/usr/bin/env bash
# A repo with no comment standard: CLAUDE.md has a `## Coding standards` heading with no link to
# the doc, and AGENTS.md has no `## Code Review Rules` heading.
set -euo pipefail
cp -R "$(dirname "$0")/../fixtures/ts-mixed/." .
cat > CLAUDE.md <<'EOF'
# Shop

## Coding standards

- TypeScript: strict mode, no `any`.
EOF
cat > AGENTS.md <<'EOF'
# Agent notes

Run `npm test` before you push.

## Pull requests

- Keep each pull request to one change.
EOF
