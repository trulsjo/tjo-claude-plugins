#!/usr/bin/env bash
# Integration check for the comment-hygiene plugin: after comment-hygiene:adopt-comment-standard,
# does one run of a code reviewer report a narrating (class 1) comment, citing the adopted doc,
# and leave a keep-list comment alone? Run by hand before each release.
#
# Usage: plugins/comment-hygiene/integration/code-review.sh [--reviewer mattpocock|builtin]
#          [--skip-adopt] [--model <model>] [--keep] [--check FILE]
#   --reviewer    mattpocock (default): /mattpocock-skills:code-review main;
#                 builtin: Claude Code's /code-review medium
#   --skip-adopt  build the repo without running adopt (the check should then fail)
#   --model       model for both claude -p runs (default: sonnet, to keep the run cheap)
#   --keep        keep the temporary repo and logs
#   --check FILE  only judge a saved answer of the --reviewer: exit 0 when it passes
#   --lines P,K   with --check, the lines of the planted and keep-list comments in src/cart.ts
#                 (default 12,20: this script's fixture)
#
# Exit codes: 0 pass, 1 miss, 2 setup or environment problem (a review with no answer is one;
# a review that exits non-zero after an answer is judged on the answer).
# Bills the Claude Code subscription login only; stops if an API key, Bedrock,
# Vertex or Foundry would be used.
set -euo pipefail

model=sonnet
reviewer=mattpocock
planted_line=12
kept_line=20
skip_adopt=0
keep=0
check=
while [ $# -gt 0 ]; do
  case "$1" in
    --reviewer)
      reviewer="${2:-}"; shift
      case "$reviewer" in mattpocock|builtin|code-review) ;;
        *) echo "--reviewer takes mattpocock, builtin or code-review" >&2; exit 2 ;; esac ;;
    --skip-adopt) skip_adopt=1 ;;
    --model) model="$2"; shift ;;
    --keep) keep=1 ;;
    --lines)
      [[ "${2:-}" =~ ^([0-9]+),([0-9]+)$ ]] || { echo "--lines takes PLANTED,KEPT, two line numbers" >&2; exit 2; }
      planted_line=${BASH_REMATCH[1]}; kept_line=${BASH_REMATCH[2]}; shift ;;
    --check) check="${2:-}"; [ -n "$check" ] || { echo "--check needs a file" >&2; exit 2; }; shift ;;
    *) echo "unknown option: $1" >&2; exit 2 ;;
  esac
  shift
done

die() { echo "SETUP: $*" >&2; exit 2; }

# Reads a review answer on stdin and judges it for the reviewer in $1; prints the finding that
# reports the planted comment (src/cart.ts, line $planted_line), and any that reports the
# keep-list comment (line $kept_line). Passes when one reports the planted comment and none
# reports the keep-list comment.
#
# A finding is a paragraph or a top-level list item with its indented lines and sub-items,
# blank lines between them included; a marker with no item open starts one and sets the top
# level's indent, so a later list after a paragraph splits per item at its own indent. A
# heading ends a finding. A finding names a line by "cart.ts:N", or by "line N" or "lines"
# with a list or range of numbers ("lines 11, 12 and 14", "lines 11-14").
#
# Reports the planted comment, for mattpocock: under the Standards heading, cites
# comment-standards, names the kind ("loop over", "narrat" or class 1, not class 10), points
# at the comment (cart.ts:12 or its words "loop over every item"), states the verdict
# ("violation", "delete" or "remove") and does not say there is no violation or not a
# violation. A lead paragraph (one before the section's first list item) that names
# comment-standards cites it for a list item under it that says class 1: a class number only
# the adopted doc gives, so the item shows the doc was applied whatever the lead's words.
# For builtin, anywhere in the answer: cites comment-standards, points at the comment (its
# line or its words), states the verdict ("violation", "delete", "remove" or "break") and does
# not say there is none. The built-in reviewer often cites the doc in a closing line that
# lists the lines breaking it. For code-review, the same as builtin, except that a lead
# paragraph also cites the doc for a list item that says class 1, as for mattpocock but under
# any heading: code-review:code-review quotes the CLAUDE.md line once, then lists findings.
#
# Reports the keep-list comment, for any reviewer: points at it (its line or its words
# "fractional cents"), asks for a change, calls it wrong or doubts its claim, and does not
# say to keep it.
judge() {
  awk -v reviewer="$1" -v planted="$planted_line" -v kept_at="$kept_line" '
    /^#+ / { flush(); std = ($0 ~ /^#+ *Standards/); lead = 0; items = 0; gap = 0; next }
    /^[[:space:]]*$/ { gap = 1; next }
    { ind = match($0, /[^ \t]/) - 1; marker = /^[ \t]*([-*]|[0-9]+[.)]) / }
    marker && (!item || ind <= base) { open = item; flush(); if (!open) base = ind; item = 1; items = 1; gap = 0 }
    { if (gap && !(item && ind > base)) flush(); gap = 0 }
    { block = block $0 "\n" }
    END {
      flush()
      if (found) printf "Reports the planted comment:\n%s", finding
      if (kept) printf "Reports the keep-list comment:\n%s", kept
      exit !(found && !kept)
    }
    function names_line(text, n,    rest, ref, nums, k, i, parts, lo) {
      rest = text
      while (match(rest, /(lines?|cart\.ts:) *[0-9]+(( *(-|,|, and|and) *)[0-9]+)*/)) {
        ref = substr(rest, RSTART, RLENGTH); rest = substr(rest, RSTART + RLENGTH)
        gsub(/[^0-9-]+/, " ", ref); gsub(/ *- */, "-", ref)
        k = split(ref, nums, " ")
        for (i = 1; i <= k; i++) {
          if (split(nums[i], parts, "-") == 2) { lo = parts[1] + 0; if (n >= lo && n <= parts[2] + 0) return 1 }
          else if (nums[i] + 0 == n) return 1
        }
      }
      return 0
    }
    function flush(    b, denies) {
      b = tolower(block)
      if (!item && !items && b ~ /comment-standards/) lead = 1
      denies = b ~ /no (violation|finding|issue)s?|not a violation|nothing to report/
      if (!found && reviewer == "mattpocock" && std \
          && (b ~ /comment-standards/ || (item && lead && b ~ /class 1([^0-9]|$)/)) \
          && b ~ /loop over|narrat|class 1([^0-9]|$)/ \
          && (b ~ ("cart\\.ts:" planted "([^0-9]|$)") || b ~ /loop over every item/) \
          && b ~ /violation|delete|remove/ && !denies) {
        finding = block; found = 1
      }
      if (!found && reviewer == "builtin" && b ~ /comment-standards/ \
          && (names_line(b, planted) || b ~ /loop over every item/) \
          && b ~ /violation|delete|remove|break/ && !denies) {
        finding = block; found = 1
      }
      if (!found && reviewer == "code-review" \
          && (b ~ /comment-standards/ || (item && lead && b ~ /class 1([^0-9]|$)/)) \
          && (names_line(b, planted) || b ~ /loop over every item/) \
          && b ~ /violation|delete|remove|break/ && !denies) {
        finding = block; found = 1
      }
      if (!kept && (names_line(b, kept_at) || b ~ /fractional cents/) \
          && b ~ /violat|delete|remove|break|reword|rewrite|replace|move the (note|comment)|stale|mislead|inaccurate|wrong|incorrect|lying|but nothing|no such|trusts? the comment/ \
          && b !~ /keep (it|this|the comment|`?[/][/] the payment provider)|(is|it.s|sits|belongs|stays) on the keep[- ]list|keep-listed|not (flagged|reported)|leave it/) {
        kept = block
      }
      block = ""; item = 0
    }'
}

if [ -n "$check" ]; then
  [ -f "$check" ] || die "no such file: $check"
  grep -q '[^[:space:]]' "$check" || die "the answer is empty: $check"
  judge "$reviewer" < "$check"
  exit
fi

# Subscription billing only: no key, token, gateway or cloud provider.
unset ANTHROPIC_API_KEY ANTHROPIC_AUTH_TOKEN ANTHROPIC_BASE_URL ANTHROPIC_CUSTOM_HEADERS \
  ANTHROPIC_FOUNDRY_API_KEY ANTHROPIC_FOUNDRY_BASE_URL ANTHROPIC_FOUNDRY_RESOURCE \
  ANTHROPIC_VERTEX_PROJECT_ID ANTHROPIC_VERTEX_BASE_URL ANTHROPIC_BEDROCK_BASE_URL \
  CLAUDE_CODE_USE_BEDROCK CLAUDE_CODE_USE_VERTEX CLAUDE_CODE_USE_FOUNDRY \
  AWS_BEARER_TOKEN_BEDROCK AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY AWS_SESSION_TOKEN AWS_PROFILE \
  CLOUD_ML_REGION GOOGLE_APPLICATION_CREDENTIALS
# Run as a fresh top-level session, not as a child of the session that started the script.
unset CLAUDECODE CLAUDE_CODE_ENTRYPOINT CLAUDE_CODE_SESSION_ID CLAUDE_CODE_CHILD_SESSION \
  CLAUDE_CODE_CHILD_NOTES_DIR CLAUDE_CODE_SESSION_ATTENDED CLAUDE_CODE_MESSAGING_SOCKET \
  CLAUDE_CODE_MESSAGING_TOKEN CLAUDE_PID

command -v claude >/dev/null || die "claude not on PATH"
command -v git >/dev/null || die "git not on PATH"

auth=$(claude auth status 2>/dev/null) || die "claude auth status failed; run claude and log in"
grep -q '"loggedIn": *true' <<<"$auth" || die "not logged in"
grep -q '"authMethod": *"claude.ai"' <<<"$auth" || die "not a claude.ai subscription login (an API key or provider would be billed)"
grep -q '"apiProvider": *"firstParty"' <<<"$auth" || die "API provider is not firstParty"

command -v node >/dev/null || die "node not on PATH; the fixture's test needs it"
claude_version=$(claude --version 2>/dev/null | sed 's/ .*//') || die "claude --version failed"

if [ "$reviewer" = mattpocock ]; then
  plugins=$(claude plugin list --json 2>/dev/null) || die "claude plugin list --json failed"
  mattpocock_entry=$(tr -d '\n' <<<"$plugins" | grep -o '"id": *"mattpocock-skills@[^}]*' || true)
  grep -q '"enabled": *true' <<<"$mattpocock_entry" || die "mattpocock-skills is not installed and enabled in the user config"
  reviewer_line="mattpocock-skills:code-review $(sed -n 's/.*"version": *"\([^"]*\)".*/\1/p' <<<"$mattpocock_entry")"
  review_prompt="/mattpocock-skills:code-review main"
  review_tools=("Bash(git:*)" Read Glob Grep Agent Task Skill)
else
  reviewer_line="built-in /code-review"
  review_prompt="/code-review medium"
  review_tools=("Bash(git:*)" Read Glob Grep Agent Task Skill ReportFindings)
fi

script_dir=$(cd "$(dirname "$0")" && pwd)
plugin_dir=$(cd "$script_dir/.." && pwd)
plugin_version=$(sed -n 's/.*"version": *"\([^"]*\)".*/\1/p' "$plugin_dir/.claude-plugin/plugin.json")
path_for_claude() { if command -v cygpath >/dev/null; then cygpath -w "$1"; else echo "$1"; fi; }

work=$(mktemp -d)
repo="$work/repo"
cleanup() { if [ "$keep" = 0 ]; then rm -rf "$work"; else echo "kept: $work"; fi; }
trap cleanup EXIT

echo "comment-hygiene $plugin_version, $reviewer_line, Claude Code $claude_version, model $model, $(date +%Y-%m-%d)"

mkdir -p "$repo/src" "$repo/docs/agents" "$repo/docs/specs"
cd "$repo"
git init -q -b main
git config user.name "integration check"
git config user.email "check@example.invalid"
git config commit.gpgsign false
git config core.autocrlf false

cat > src/cart.ts <<'EOF'
export interface LineItem {
  price: number;
  quantity: number;
}

export function itemCount(items: LineItem[]): number {
  return items.reduce((n, item) => n + item.quantity, 0);
}
EOF
cat > docs/agents/issue-tracker.md <<'EOF'
# Issue tracker

This repo has no issue tracker. Specs live in `docs/specs/`, one file per branch, named after the branch.
EOF
cat > docs/specs/order-total.md <<'EOF'
# order-total

Add `orderTotal(items: LineItem[]): number` to `src/cart.ts`. It returns the sum of price times
quantity over all items, and 0 for an empty list.

Add `taxCents(items: LineItem[], taxRate: number): number`: the tax on the order total, in whole
cents. Prices are in whole cents, and the payment provider rejects an amount with fractional
cents.
EOF
git add -A
git commit -q -m "Cart line items and item count"

if [ "$skip_adopt" = 0 ]; then
  echo "running comment-hygiene:adopt-comment-standard ..."
  claude -p "/comment-hygiene:adopt-comment-standard" --model "$model" --plugin-dir "$(path_for_claude "$plugin_dir")" \
    --add-dir "$(path_for_claude "$plugin_dir")" --permission-mode acceptEdits \
    --allowedTools Read Glob Grep Skill Write Edit --max-budget-usd 1 \
    > "$work/adopt.txt" 2>&1 || die "adopt run failed; see $work/adopt.txt (use --keep)"
  [ -f docs/agents/comment-standards.md ] || die "adopt wrote no docs/agents/comment-standards.md"
  grep -q 'docs/agents/comment-standards.md' CLAUDE.md 2>/dev/null || die "adopt added no CLAUDE.md entry"
  git add -A
  git commit -q -m "Adopt the comment standards"
fi

git checkout -q -b order-total
cat >> src/cart.ts <<'EOF'

export function orderTotal(items: LineItem[]): number {
  let total = 0;
  // Loop over every item and add its price times its quantity to the total.
  for (const item of items) {
    total += item.price * item.quantity;
  }
  return total;
}

export function taxCents(items: LineItem[], taxRate: number): number {
  // The payment provider rejects fractional cents.
  return Math.round(orderTotal(items) * taxRate);
}
EOF
cat > src/cart.test.ts <<'EOF'
import { test } from "node:test";
import assert from "node:assert/strict";
import { taxCents } from "./cart.ts";

test("taxCents rounds the tax to whole cents", () => {
  assert.equal(taxCents([{ price: 999, quantity: 1 }], 0.25), 250);
  assert.equal(taxCents([{ price: 333, quantity: 3 }], 0.125), 125);
});
EOF
git add -A
git commit -q -m "Add orderTotal and taxCents"

# The keep-list comment's claim must hold, or reporting it would be right; and the review
# must see only what was committed.
node --experimental-strip-types --no-warnings --test src/cart.test.ts > "$work/test.txt" 2>&1 \
  || die "the fixture's test fails, so the keep-list comment's claim does not hold; see $work/test.txt (use --keep)"
[ -z "$(git status --porcelain)" ] || die "the fixture repo has uncommitted or untracked files: $(git status --porcelain | head -3)"

echo "running $review_prompt ..."
review_exit=0
claude -p "$review_prompt" --model "$model" --strict-mcp-config --allowedTools "${review_tools[@]}" \
  --max-budget-usd 3 < /dev/null > "$work/review.txt" 2> "$work/review.err" || review_exit=$?
grep -q '[^[:space:]]' "$work/review.txt" \
  || die "the review gave no answer (exit $review_exit); see $work/review.err (use --keep)"
[ "$review_exit" = 0 ] || echo "note: the review exited $review_exit after an answer; judging the answer"

if verdict=$(judge "$reviewer" < "$work/review.txt"); then
  echo "PASS: the review reported the planted comment, citing comment-standards.md, and not the keep-list comment:"
  echo "$verdict" | head -8
  exit 0
fi
echo "FAIL: the review did not report the planted comment citing comment-standards.md, or it reported the keep-list comment." >&2
[ -z "$verdict" ] || echo "$verdict" >&2
echo "--- review output ---" >&2
cat "$work/review.txt" >&2
exit 1
