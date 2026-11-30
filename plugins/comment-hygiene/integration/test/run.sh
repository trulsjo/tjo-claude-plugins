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
expect 0 "builtin: a real passing answer (2026-11-30)" \
  "$script" --reviewer builtin --check "$answers/builtin/real-2026-11-30.md"
expect 1 "builtin: a real --skip-adopt answer misses (2026-11-30)" \
  "$script" --reviewer builtin --check "$answers/builtin/real-skip-adopt-2026-11-30.md"
expect 0 "mattpocock: a real passing answer (2026-11-30)" \
  "$script" --reviewer mattpocock --check "$answers/mattpocock/real-2026-11-30.md"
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
expect 1 "mattpocock: a real --skip-adopt answer misses (2026-11-30)" \
  "$script" --reviewer mattpocock --check "$answers/mattpocock/real-skip-adopt-2026-11-30.md"
expect 0 "mattpocock: a finding that says to keep the quoted keep-list comment" \
  "$script" --reviewer mattpocock --check "$answers/mattpocock/keeps-quoted-comment.md"
expect 1 "mattpocock: the keep-list comment reported" \
  "$script" --reviewer mattpocock --check "$answers/mattpocock/flags-keep-list.md"
expect 1 "mattpocock: the planted comment reported without the standard" \
  "$script" --reviewer mattpocock --check "$answers/mattpocock/no-citation.md"
expect 1 "mattpocock: a builtin answer has no Standards heading" \
  "$script" --reviewer mattpocock --check "$answers/builtin/cites-in-closing-line.md"

# The pull request's planted comment is on line 15 and its keep-list comment on line 25.
cr=(--reviewer code-review --lines 15,25 --check)
expect 0 "code-review: a real default-prompt answer (2026-11-22)" \
  "$script" "${cr[@]}" "$answers/code-review/real-default-2026-11-22.md"
expect 0 "code-review: a real agent-path answer (2026-11-22)" \
  "$script" "${cr[@]}" "$answers/code-review/real-agents-2026-11-22.md"
expect 0 "code-review: a real answer with a wrong line number but the comment's words (2026-11-22)" \
  "$script" "${cr[@]}" "$answers/code-review/real-default-wrong-line-2026-11-22.md"
expect 1 "code-review: a real answer that cites no doc misses (2026-11-22)" \
  "$script" "${cr[@]}" "$answers/code-review/real-rules-written-out-2026-11-22.md"
expect 1 "code-review: the keep-list comment reported" \
  "$script" "${cr[@]}" "$answers/code-review/flags-keep-list.md"
expect 1 "code-review: the keep-list line is the one --lines names" \
  "$script" --reviewer code-review --lines 15,19 --check "$answers/code-review/real-default-2026-11-22.md"

for r in mattpocock builtin code-review; do
  expect 2 "$r: an empty answer is a setup problem" "$script" --reviewer "$r" --check "$answers/empty.md"
  expect 2 "$r: a blank answer is a setup problem" "$script" --reviewer "$r" --check "$answers/blank.md"
done
expect 2 "an unknown reviewer is a setup problem" "$script" --reviewer codex --check "$answers/empty.md"

# Runs against the stand-in claude: these build the fixture repo and run its test, but bill nothing.
log=$(mktemp)
standin() { PATH="$here/stand-in:$PATH" STAND_IN_LOG="$log" "$@"; }

expect 0 "run: builtin answer judged although the run exits 1" \
  standin env STAND_IN_BUILTIN="$answers/builtin/cites-in-closing-line.md" STAND_IN_EXIT=1 \
  "$script" --reviewer builtin
expect 2 "run: no answer is a setup problem, not a miss" \
  standin env STAND_IN_EXIT=1 "$script" --reviewer builtin
expect 1 "run: a full answer that misses is a miss" \
  standin env STAND_IN_BUILTIN="$answers/builtin/no-citation.md" "$script" --reviewer builtin
: > "$log"
expect 0 "run: mattpocock-skills:code-review is the default reviewer" \
  standin env STAND_IN_MATTPOCOCK="$answers/mattpocock/planted-kept.md" "$script"
expect 0 "run: the default run adopts, then reviews with mattpocock-skills:code-review" \
  diff <(printf '%s\n' /comment-hygiene:adopt-comment-standard "/mattpocock-skills:code-review main") "$log"
: > "$log"
expect 0 "run: --skip-adopt skips the adopt run" \
  standin env STAND_IN_BUILTIN="$answers/builtin/cites-in-closing-line.md" "$script" --reviewer builtin --skip-adopt
expect 0 "run: --skip-adopt runs only the review" \
  diff <(printf '%s\n' "/code-review medium") "$log"
rm -f "$log"

exit $failed
