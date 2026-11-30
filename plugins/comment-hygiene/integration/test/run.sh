#!/usr/bin/env bash
# Tests for code-review.sh: its judges on saved answers, and its runs against a stand-in claude.
# Usage: plugins/comment-hygiene/integration/test/run.sh
set -uo pipefail

here=$(cd "$(dirname "$0")" && pwd)
script="$here/../code-review.sh"
answers="$here/answers"
failed=0

# expect <exit code> <name> <command...>
expect() {
  local want=$1 name=$2; shift 2
  local out got
  out=$("$@" 2>&1); got=$?
  if [ "$got" = "$want" ]; then
    echo "ok   $name"
  else
    echo "FAIL $name: exit $got, expected $want"; echo "$out" | sed 's/^/     /'
    failed=1
  fi
}

expect 0 "builtin: citation on a closing line that names the planted line" \
  "$script" --reviewer builtin --check "$answers/builtin/cites-in-closing-line.md"
expect 0 "builtin: citation on a line that lists the planted line among others" \
  "$script" --reviewer builtin --check "$answers/builtin/cites-in-line-list.md"
expect 1 "builtin: the planted comment reported without the standard" \
  "$script" --reviewer builtin --check "$answers/builtin/no-citation.md"
expect 1 "builtin: the keep-list comment reported in a finding" \
  "$script" --reviewer builtin --check "$answers/builtin/flags-keep-list.md"
expect 1 "builtin: the keep-list comment's claim doubted" \
  "$script" --reviewer builtin --check "$answers/builtin/keep-list-claim-doubted.md"
expect 1 "builtin: the keep-list line listed as breaking the standard" \
  "$script" --reviewer builtin --check "$answers/builtin/keep-list-in-citation.md"
expect 1 "builtin: a mattpocock answer is judged as a builtin one and misses" \
  "$script" --reviewer builtin --check "$answers/mattpocock/no-citation.md"

expect 0 "mattpocock: planted comment under Standards, keep-list comment kept" \
  "$script" --reviewer mattpocock --check "$answers/mattpocock/planted-kept.md"
expect 0 "mattpocock: the default reviewer" \
  "$script" --check "$answers/mattpocock/planted-kept.md"
expect 1 "mattpocock: the keep-list comment reported" \
  "$script" --reviewer mattpocock --check "$answers/mattpocock/flags-keep-list.md"
expect 1 "mattpocock: the planted comment reported without the standard" \
  "$script" --reviewer mattpocock --check "$answers/mattpocock/no-citation.md"
expect 1 "mattpocock: a builtin answer has no Standards heading" \
  "$script" --reviewer mattpocock --check "$answers/builtin/cites-in-closing-line.md"

for r in mattpocock builtin; do
  expect 2 "$r: an empty answer is a setup problem" "$script" --reviewer "$r" --check "$answers/empty.md"
  expect 2 "$r: a blank answer is a setup problem" "$script" --reviewer "$r" --check "$answers/blank.md"
done
expect 2 "an unknown reviewer is a setup problem" "$script" --reviewer codex --check "$answers/empty.md"

exit $failed
