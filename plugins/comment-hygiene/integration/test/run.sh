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
expect 1 "builtin: a finding for the planted line of another file misses" \
  "$script" --reviewer builtin --check "$answers/builtin/other-path.md"
expect 1 "builtin: a finding that says not to remove the comment misses" \
  "$script" --reviewer builtin --check "$answers/builtin/negated-verdict.md"
expect 1 "builtin: a finding located in other/src/cart.ts misses" \
  "$script" --reviewer builtin --check "$answers/builtin/other-src-path.md"
expect 1 "builtin: a finding that says the comment must not be removed misses" \
  "$script" --reviewer builtin --check "$answers/builtin/must-not-be-removed.md"
expect 0 "builtin: \"do not delete the loop itself\" beside the verdict passes" \
  "$script" --reviewer builtin --check "$answers/builtin/keeps-loop.md"
expect 0 "builtin: a finding on src/cart.ts:12 that names lib/cart.ts for contrast passes" \
  "$script" --reviewer builtin --check "$answers/builtin/contrast-lib.md"
expect 1 "builtin: other/cart.ts:12 beside src/cart.ts:99 misses" \
  "$script" --reviewer builtin --check "$answers/builtin/other-path-beside-src-line.md"
expect 1 "builtin: an objectless \"Do not remove.\" misses" \
  "$script" --reviewer builtin --check "$answers/builtin/objectless-do-not-remove.md"
for located in dot-src-path bare-cart-path absolute-posix-path absolute-windows-path diff-path; do
  expect 0 "builtin: a finding located at the planted line by $located passes" \
    "$script" --reviewer builtin --check "$answers/builtin/$located.md"
done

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
expect 1 "mattpocock: a finding for the planted line of another file misses" \
  "$script" --reviewer mattpocock --check "$answers/mattpocock/other-path.md"

# The pull request's planted comment is on line 15 and its keep-list comment on line 25.
cr=(--reviewer code-review --lines 15,25 --check)
expect 0 "code-review: a real default-prompt answer (2026-11-22)" \
  "$script" "${cr[@]}" "$answers/code-review/real-default-2026-11-22.md"
expect 0 "code-review: a real agent-path answer (2026-11-22)" \
  "$script" "${cr[@]}" "$answers/code-review/real-agents-2026-11-22.md"
expect 0 "code-review: a real answer with a wrong line number but the comment's words (2026-11-22)" \
  "$script" "${cr[@]}" "$answers/code-review/real-default-wrong-line-2026-11-22.md"
expect 0 "code-review: a real answer with its findings in a table (2026-11-30, the notes after it cut)" \
  "$script" "${cr[@]}" "$answers/code-review/real-agents-table-2026-11-30.md"
expect 1 "code-review: a real answer that cites no doc misses (2026-11-22)" \
  "$script" "${cr[@]}" "$answers/code-review/real-rules-written-out-2026-11-22.md"
expect 1 "code-review: the keep-list comment reported" \
  "$script" "${cr[@]}" "$answers/code-review/flags-keep-list.md"
expect 1 "code-review: a table row for the planted line of another file misses" \
  "$script" "${cr[@]}" "$answers/code-review/other-path.md"
expect 0 "code-review: a finding on src/cart.ts:15 that also names test/cart.ts passes" \
  "$script" "${cr[@]}" "$answers/code-review/second-cart-path.md"
expect 0 "code-review: a finding located by a blob link to src/cart.ts#L15 passes" \
  "$script" "${cr[@]}" "$answers/code-review/blob-link.md"
expect 1 "code-review: a finding located by a blob link to lib/cart.ts#L15 misses" \
  "$script" "${cr[@]}" "$answers/code-review/blob-link-other-file.md"
expect 0 "code-review: a finding located by a blob link to the lines 14-18 of src/cart.ts passes" \
  "$script" "${cr[@]}" "$answers/code-review/blob-link-range.md"
expect 1 "code-review: the keep-list line is the one --lines names" \
  "$script" --reviewer code-review --lines 15,19 --check "$answers/code-review/real-default-2026-11-22.md"

for r in mattpocock builtin code-review; do
  expect 2 "$r: an empty answer is a setup problem" "$script" --reviewer "$r" --check "$answers/empty.md"
  expect 2 "$r: a blank answer is a setup problem" "$script" --reviewer "$r" --check "$answers/blank.md"
done
expect 2 "an unknown reviewer is a setup problem" "$script" --reviewer codex --check "$answers/empty.md"
expect 2 "--model with no value is a setup problem" "$script" --model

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

# The detection check against the stand-in claude, whose plugin list enables mattpocock-skills
# and code-review. Codex is taken off PATH, or put on it as codex or codex.exe.
no_codex=
IFS=: read -ra dirs <<<"$PATH"
for d in "${dirs[@]}"; do [ -x "$d/codex" ] || [ -x "$d/codex.exe" ] || no_codex="${no_codex:+$no_codex:}$d"; done
detection="$answers/detection"
detect() { standin env PATH="$here/stand-in:$no_codex" "$@"; }
: > "$log"
expect 0 "detect: the reviewers reported are the enabled plugins and the built-in" \
  detect env STAND_IN_SETUP="$detection/two-plugins.md" "$script" --detect
expect 0 "detect: the run is one setup-comment-review run, with no adopt" \
  diff <(printf '%s\n' /comment-hygiene:setup-comment-review) "$log"
expect 0 "detect: --model and --keep apply" \
  detect env STAND_IN_SETUP="$detection/two-plugins.md" "$script" --detect --model opus --keep
expect 2 "detect: --reviewer does not apply" \
  detect env STAND_IN_SETUP="$detection/two-plugins.md" "$script" --detect --reviewer builtin
expect 2 "detect: --lines does not apply" \
  detect env STAND_IN_SETUP="$detection/two-plugins.md" "$script" --detect --lines 12,20
expect 2 "--model followed by another option is a setup problem" \
  standin env STAND_IN_MATTPOCOCK="$answers/mattpocock/planted-kept.md" "$script" --model --keep
expect 1 "detect: Codex reported in use with no codex on PATH" \
  detect env STAND_IN_SETUP="$detection/codex-in-use.md" "$script" --detect
expect 1 "detect: the built-in /code-review not reported" \
  detect env STAND_IN_SETUP="$detection/builtin-missing.md" "$script" --detect
expect 1 "detect: a question in place of the report" \
  detect env STAND_IN_SETUP="$detection/asks.md" "$script" --detect
expect 2 "detect: no answer is a setup problem" \
  detect "$script" --detect
expect 1 "detect: a run that writes to the repo" \
  detect env STAND_IN_SETUP="$detection/two-plugins.md" STAND_IN_SETUP_WRITES=1 "$script" --detect
expect 2 "detect: --check does not apply" \
  "$script" --detect --check "$detection/two-plugins.md"
codex_bin=$(mktemp -d)
printf '#!/bin/sh\necho codex-cli 0.0.0\n' > "$codex_bin/codex.exe"; chmod +x "$codex_bin/codex.exe"
expect 0 "detect: codex.exe on PATH puts Codex in use" \
  detect env PATH="$codex_bin:$here/stand-in:$no_codex" STAND_IN_SETUP="$detection/codex-in-use.md" "$script" --detect
mv "$codex_bin/codex.exe" "$codex_bin/codex"
expect 0 "detect: codex on PATH puts Codex in use" \
  detect env PATH="$codex_bin:$here/stand-in:$no_codex" STAND_IN_SETUP="$detection/codex-in-use.md" "$script" --detect
expect 1 "detect: Codex reported skipped with codex on PATH" \
  detect env PATH="$codex_bin:$here/stand-in:$no_codex" STAND_IN_SETUP="$detection/two-plugins.md" "$script" --detect
rm -rf "$codex_bin"
expect 0 "detect: ecc@ecc puts ECC in use; a disabled plugin and a built-in plugin do not count" \
  detect env STAND_IN_PLUGINS="$detection/plugins-ecc.json" STAND_IN_SETUP="$detection/ecc.md" "$script" --detect
expect 1 "detect: a disabled plugin reported in use" \
  detect env STAND_IN_PLUGINS="$detection/plugins-ecc.json" STAND_IN_SETUP="$detection/ecc-compound-in-use.md" "$script" --detect
expect 0 "detect: ECC's former id everything-claude-code puts it in use" \
  detect env STAND_IN_PLUGINS="$detection/plugins-ecc-old-id.json" STAND_IN_SETUP="$detection/ecc.md" "$script" --detect
expect 1 "detect: a row whose first cell is \"not the built-in /code-review\" does not report the built-in" \
  detect env STAND_IN_SETUP="$detection/not-builtin.md" "$script" --detect
expect 1 "detect: a Skipped item that only mentions Codex does not skip it" \
  detect env STAND_IN_SETUP="$detection/codex-not-named-skipped.md" "$script" --detect
expect 0 "detect: a Skipped line that ends in a period skips its last reviewer" \
  detect env STAND_IN_SETUP="$detection/skipped-ends-in-period.md" "$script" --detect
expect 0 "detect: a Skipped line that joins its last two names with \"and\" skips both" \
  detect env STAND_IN_SETUP="$detection/skipped-joined-by-and.md" "$script" --detect
expect 1 "detect: a backslash inside a Skipped item does not make it Codex" \
  detect env STAND_IN_SETUP="$detection/skipped-backslash-inside-label.md" "$script" --detect

# --reviewer code-review against the stand-in gh: the scratch repository is a local repo whose
# main links the standard, with pull request 1 adding the planted comment on line 15 and the
# keep-list comment on line 25 of src/cart.ts, and pull request 2 adding neither.
remote=$(mktemp -d)
git -C "$remote" init -q -b main
git -C "$remote" config user.name test; git -C "$remote" config user.email test@example.invalid
git -C "$remote" config commit.gpgsign false; git -C "$remote" config core.autocrlf false
mkdir -p "$remote/src" "$remote/docs/agents"
echo "# Comment standards" > "$remote/docs/agents/comment-standards.md"
printf '# Shop\n\n## Coding standards\n\n- Comments: follow docs/agents/comment-standards.md\n' > "$remote/CLAUDE.md"
printf 'export interface LineItem {\n  /** Price in whole cents. */\n  priceCents: number;\n  /** How many. */\n  quantity: number;\n}\n\n' > "$remote/src/cart.ts"
printf 'export function itemCount(items: LineItem[]): number {\n  return items.reduce((n, item) => n + item.quantity, 0);\n}\n' >> "$remote/src/cart.ts"
git -C "$remote" add -A; git -C "$remote" commit -q -m base
git -C "$remote" update-ref refs/pull/2/head HEAD
git -C "$remote" checkout -q -b cart-totals
cat >> "$remote/src/cart.ts" <<'EOF'

// Now uses integer cents instead of floats.
export function totalCents(items: LineItem[]): number {
  let total = 0;
  // loop over every item and add its price times its quantity
  for (const item of items) {
    total += item.priceCents * item.quantity;
  }
  // console.debug(total);
  // TODO: support discounts
  return total;
}

export function taxCents(items: LineItem[], taxRate: number): number {
  // The payment provider rejects fractional cents.
  return Math.round(totalCents(items) * taxRate);
}
EOF
git -C "$remote" commit -q -am "Add cart totals and tax"
git -C "$remote" update-ref refs/pull/1/head HEAD
git -C "$remote" checkout -q main
counts=$(mktemp -u)
# prints <text> <command...>: the command's output holds the text
prints() { local text=$1; shift; "$@" 2>&1 | grep -F "$text" > /dev/null; }
pr() { standin env STAND_IN_REPO=owner/scratch STAND_IN_REMOTE="$remote" STAND_IN_PRS="1 main" \
  STAND_IN_COUNTS="$counts" STAND_IN_CODE_REVIEW="$answers/code-review/real-default-2026-11-22.md" "$@"; }

expect 2 "code-review: no --repo is a setup problem" \
  pr "$script" --reviewer code-review
expect 2 "code-review: a repository that cannot be reached is a setup problem" \
  pr "$script" --reviewer code-review --repo owner/missing
expect 2 "code-review: no open pull request is a setup problem" \
  pr env STAND_IN_PRS= "$script" --reviewer code-review --repo owner/scratch
expect 2 "code-review: no pull request that adds the two comments is a setup problem" \
  pr env STAND_IN_PRS="2 main" "$script" --reviewer code-review --repo owner/scratch
expect 2 "code-review: --skip-adopt does not apply, the base holds the standard" \
  pr "$script" --reviewer code-review --repo owner/scratch --skip-adopt
: > "$log"
expect 0 "code-review: a passing answer on the pull request's lines passes" \
  pr "$script" --reviewer code-review --repo owner/scratch
expect 0 "code-review: the run reviews pull request 1 and adopts nothing" \
  diff <(printf '%s\n' "/code-review:code-review 1") "$log"
# These answers name the line only, not the comment's words, so they pass only on the line the
# pull request puts the planted comment on.
expect 0 "code-review: an answer naming only the planted comment's line in the pull request passes" \
  pr env STAND_IN_CODE_REVIEW="$answers/code-review/line-only.md" "$script" --reviewer code-review --repo owner/scratch
expect 1 "code-review: an answer naming only the line after it misses" \
  pr env STAND_IN_CODE_REVIEW="$answers/code-review/line-only-adjacent.md" "$script" --reviewer code-review --repo owner/scratch
expect 0 "code-review: the suitable pull request is found after an unsuitable one" \
  pr env STAND_IN_PRS="$(printf '2 main\n1 main')" "$script" --reviewer code-review --repo owner/scratch
expect 0 "code-review: a run without agents says so" \
  prints "launched no agents" pr "$script" --reviewer code-review --repo owner/scratch
expect 0 "code-review: a run that launches agents says how many" \
  prints "launched 3 agents" pr env STAND_IN_AGENTS=3 "$script" --reviewer code-review --repo owner/scratch
expect 1 "code-review: an answer that reports the keep-list comment misses" \
  pr env STAND_IN_CODE_REVIEW="$answers/code-review/flags-keep-list.md" "$script" --reviewer code-review --repo owner/scratch
expect 2 "code-review: no answer is a setup problem" \
  pr env STAND_IN_CODE_REVIEW= "$script" --reviewer code-review --repo owner/scratch
expect 1 "code-review: a new comment on the pull request fails a passing answer" \
  pr env STAND_IN_POST=1 "$script" --reviewer code-review --repo owner/scratch
rm -f "$counts"
expect 1 "code-review: a new inline review comment on the pull request fails a passing answer" \
  pr env STAND_IN_POST_INLINE=1 "$script" --reviewer code-review --repo owner/scratch
rm -rf "$remote" "$counts" "$log"

exit $failed
