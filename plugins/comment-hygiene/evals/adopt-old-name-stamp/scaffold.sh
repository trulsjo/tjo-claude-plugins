#!/usr/bin/env bash
# A repo adopted at 0.1.0, when the plugin was named comments: the stamp has the old wording,
# the rubric is current, and the doc has local rules of its own.
set -euo pipefail
plugin="$(dirname "$0")/../.."
cp -R "$(dirname "$0")/../fixtures/ts-mixed/." .
mkdir -p docs/agents
{
  echo "<!-- Installed by comments:adopt from the comments plugin, version 0.1.0. Re-running adopt with a newer version replaces everything above \"## Local rules\"; add this repo's own rules under that heading. -->"
  echo
  tr -d '\r' < "$plugin/rubric.md"
  echo
  echo '## Local rules'
  echo
  echo '- Money helpers keep a comment naming the rounding mode.'
  echo
  echo '### Generated code'
  echo
  echo '- Files under src/gen/ are out of scope.'
} > docs/agents/comment-standards.md
cat > CLAUDE.md <<'EOF'
# Shop

## Coding standards

- Comments: follow [docs/agents/comment-standards.md](docs/agents/comment-standards.md), the coding standard for code comments (say what, not how; what to keep, delete, refactor or move to an ADR).
EOF
