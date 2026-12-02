#!/usr/bin/env bash
# adopt-same-version's doc (the plugin's version, with a local rule), a CLAUDE.md that does not
# mention it, and setup-review-no-doc's AGENTS.md.
set -euo pipefail
bash "$(dirname "$0")/../adopt-same-version/scaffold.sh"
bash "$(dirname "$0")/../setup-review-no-doc/scaffold.sh"
