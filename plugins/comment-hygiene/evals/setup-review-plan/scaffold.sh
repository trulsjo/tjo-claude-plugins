#!/usr/bin/env bash
# A repo adopted at the plugin's current version, with all four files reviewers read:
# AGENTS.md with no `## Code Review Rules` heading, CONTRIBUTING.md with a `## Coding standards`
# heading followed by another section, CODING_STANDARDS.md that already mentions the doc, and
# REVIEW.md that only imports CLAUDE.md.
set -euo pipefail
plugin="$(dirname "$0")/../.."
version="$(sed -n 's/^ *"version": *"\([^"]*\)".*/\1/p' "$plugin/.claude-plugin/plugin.json")"
cp -R "$(dirname "$0")/../fixtures/ts-mixed/." .
mkdir -p docs/agents
{
  echo "<!-- Installed by comment-hygiene:adopt-comment-standard from the comment-hygiene plugin, version $version. Re-running adopt-comment-standard with a newer version replaces everything above \"## Local rules\"; add this repo's own rules under that heading. -->"
  echo
  tr -d '\r' < "$plugin/rubric.md"
  echo
  echo '## Local rules'
} > docs/agents/comment-standards.md
cat > CLAUDE.md <<'EOF'
# Shop

## Coding standards

- TypeScript: strict mode, no `any`.
- Comments: follow [docs/agents/comment-standards.md](docs/agents/comment-standards.md), the coding standard for code comments (say what, not how; what to keep, delete, refactor or move to an ADR).
EOF
cat > AGENTS.md <<'EOF'
# Agent notes

Run `npm test` before you push.

## Pull requests

- Keep each pull request to one change.
EOF
cat > CONTRIBUTING.md <<'EOF'
# Contributing

## Coding standards

- Format with Prettier before you commit.

## Releases

Tag the release on main.
EOF
cat > CODING_STANDARDS.md <<'EOF'
# Coding standards

- Comments follow docs/agents/comment-standards.md.
- Prefer small pure functions.
EOF
cat > REVIEW.md <<'EOF'
@CLAUDE.md
EOF
