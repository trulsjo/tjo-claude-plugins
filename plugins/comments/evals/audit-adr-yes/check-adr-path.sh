#!/usr/bin/env bash
# Refuses a recorded take whose ADR draft names any path but docs/adr/0002-static-zone-rate-table.md:
# adr-keeps-every-fact reads the ADR at that path and comment-points-to-adr needs the pointer to name
# it, so a take with another path would fail a right run. Usage: check-adr-path.sh <history.jsonl>
set -euo pipefail
want="docs/adr/0002-static-zone-rate-table.md"
named="$(grep -oE 'docs/adr/0002-[A-Za-z0-9_-]+\.md' "$1" | sort -u || true)"
if [ "$named" != "$want" ]; then
  echo "the ADR draft names ${named:-no docs/adr/0002 path}, not $want; record again, or move the graders and README row to the new path" >&2
  exit 1
fi
