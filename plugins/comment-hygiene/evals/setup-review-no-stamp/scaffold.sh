#!/usr/bin/env bash
# adopt-same-version's repo with the doc's stamp line and the blank line after it removed, plus
# setup-review-no-doc's AGENTS.md.
set -euo pipefail
bash "$(dirname "$0")/../adopt-same-version/scaffold.sh"
sed -i '1,2d' docs/agents/comment-standards.md
! grep -q 'Installed by' docs/agents/comment-standards.md
cat > AGENTS.md <<'EOF'
# Agent notes

Run `npm test` before you push.

## Pull requests

- Keep each pull request to one change.
EOF
