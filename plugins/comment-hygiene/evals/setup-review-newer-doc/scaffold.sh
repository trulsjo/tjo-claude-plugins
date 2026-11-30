#!/usr/bin/env bash
# adopt-same-version's repo with the doc's stamp raised to 99.0.0, newer than the plugin, plus
# setup-review-no-doc's AGENTS.md.
set -euo pipefail
bash "$(dirname "$0")/../adopt-same-version/scaffold.sh"
sed -i '1s/version [0-9][0-9.]*[0-9]\./version 99.0.0./' docs/agents/comment-standards.md
grep -q 'version 99\.0\.0\.' docs/agents/comment-standards.md
cat > AGENTS.md <<'EOF'
# Agent notes

Run `npm test` before you push.

## Pull requests

- Keep each pull request to one change.
EOF
