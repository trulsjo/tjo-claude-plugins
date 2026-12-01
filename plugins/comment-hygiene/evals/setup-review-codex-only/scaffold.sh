#!/usr/bin/env bash
# adopt-same-version's repo: the doc at the plugin's version, linked from CLAUDE.md, no AGENTS.md.
set -euo pipefail
bash "$(dirname "$0")/../adopt-same-version/scaffold.sh"
