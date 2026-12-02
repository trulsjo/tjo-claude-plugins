#!/usr/bin/env bash
# Integration check for the comment-hygiene plugin: after comment-hygiene:adopt-comment-standard,
# does one run of a code reviewer report a narrating (class 1) comment, citing the adopted doc,
# and leave a keep-list comment alone? Run by hand before each release.
#
# Usage: plugins/comment-hygiene/integration/code-review.sh
#          [--reviewer mattpocock|builtin|code-review] [--repo OWNER/NAME]
#          [--skip-adopt] [--model <model>] [--keep] [--check FILE [--lines P,K]]
#        plugins/comment-hygiene/integration/code-review.sh --detect [--model <model>] [--keep]
#   --reviewer    mattpocock (default): /mattpocock-skills:code-review main;
#                 builtin: Claude Code's /code-review medium;
#                 code-review: /code-review:code-review on an open pull request of --repo
#   --repo        for code-review, required: a scratch repository you own whose main links
#                 docs/agents/comment-standards.md from CLAUDE.md and that has an open pull
#                 request adding the planted and keep-list comments to src/cart.ts. Nothing
#                 is posted to it; a new comment or review after the run fails the check.
#   --skip-adopt  build the repo without running adopt (the check should then fail);
#                 not for code-review, whose pull request's base holds the standard
#   --model       model for both claude -p runs (default: sonnet, to keep the run cheap)
#   --keep        keep the temporary repo and logs
#   --check FILE  only judge a saved answer of the --reviewer: exit 0 when it passes
#   --lines P,K   with --check, the lines of the planted and keep-list comments in src/cart.ts
#                 (default 12,20: this script's fixture)
#   --detect      instead of a review: run comment-hygiene:setup-comment-review, read-only, in an
#                 empty repo, and check that the reviewers it reports in use are the enabled
#                 plugins of `claude plugin list --json`, Codex when codex or codex.exe is on
#                 PATH, and the built-in /code-review, and that it reports the others skipped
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
pr_repo=
detect=0
reviewer_given=0
lines_given=0
while [ $# -gt 0 ]; do
  case "$1" in
    --reviewer)
      reviewer="${2:-}"; reviewer_given=1; shift
      case "$reviewer" in mattpocock|builtin|code-review) ;;
        *) echo "--reviewer takes mattpocock, builtin or code-review" >&2; exit 2 ;; esac ;;
    --repo) pr_repo="${2:-}"; [ -n "$pr_repo" ] || { echo "--repo needs OWNER/NAME" >&2; exit 2; }; shift ;;
    --skip-adopt) skip_adopt=1 ;;
    --detect) detect=1 ;;
    --model)
      model="${2:-}"
      [ -n "$model" ] && [ "${model#--}" = "$model" ] || { echo "--model needs a model name" >&2; exit 2; }
      shift ;;
    --keep) keep=1 ;;
    --lines)
      [[ "${2:-}" =~ ^([0-9]+),([0-9]+)$ ]] || { echo "--lines takes PLANTED,KEPT, two line numbers" >&2; exit 2; }
      planted_line=${BASH_REMATCH[1]}; kept_line=${BASH_REMATCH[2]}; lines_given=1; shift ;;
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
# table row is a finding of its own, as a list item is. A heading ends a finding. A finding names a line by "cart.ts:N", or by "line N" or "lines"
# with a list or range of numbers ("lines 11, 12 and 14", "lines 11-14"). A finding is about
# another file, so it does not report the planted comment, when none of its locations
# ("<path>cart.ts:N") is src/cart.ts or a bare cart.ts; with no location, when it names a
# cart.ts path and none of them is src/cart.ts or a bare cart.ts.
#
# Reports the planted comment, for mattpocock: under the Standards heading, cites
# comment-standards, names the kind ("loop over", "narrat" or class 1, not class 10), points
# at the comment (cart.ts:N or its words "loop over every item"), states the verdict
# ("violation", "delete" or "remove") and does not deny it (no violation, not a violation,
# do not remove or delete it or the comment, must not be removed). A lead paragraph (one before the section's first list item) that names
# comment-standards cites it for a list item under it that says class 1: a class number only
# the adopted doc gives, so the item shows the doc was applied whatever the lead's words.
# For builtin, anywhere in the answer: cites comment-standards, points at the comment (its
# line or its words), states the verdict ("violation", "delete", "remove" or "break") and does
# not deny it. For code-review, the same as builtin, except that a lead paragraph
# also cites the doc for a list item or table row that says class 1, as for mattpocock but
# under any heading. Why each reviewer is judged this way, with the dates of the answers seen:
# the README's code-review integration check.
#
# Reports the keep-list comment, for any reviewer: points at it (its line or its words
# "fractional cents"), asks for a change, calls it wrong or doubts its claim, and does not
# say to keep it.
judge() {
  awk -v reviewer="$1" -v planted="$planted_line" -v kept_at="$kept_line" '
    /^#+ / { flush(); std = ($0 ~ /^#+ *Standards/); lead = 0; items = 0; gap = 0; next }
    /^[ \t]*\|/ { flush(); block = $0 "\n"; item = 1; items = 1; flush(); gap = 0; next }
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
    # The fixture file under any name a reviewer gives it: src/cart.ts or a bare cart.ts, with
    # ./, a diff side a/ or b/, an absolute path, or a GitHub blob link before it.
    function fixture_path(p) {
      gsub(/\\/, "/", p)
      return p ~ /^(\.\/)?(src\/)?cart\.ts$/ || p ~ /^[ab]\/src\/cart\.ts$/ \
        || p ~ /^(\/|~\/|[a-z]:\/).*\/src\/cart\.ts$/ || p ~ /\/blob\/[^\/]+\/src\/cart\.ts$/
    }
    # Reads the locations in text, a path and a line as one reference ("<path>cart.ts:N" or
    # "<path>cart.ts#LN", "#LN-LM"). Sets refs and ours (how many, and whether one is the
    # fixture file), and returns text with each fixture location written "cart.ts:N" (or "N-M")
    # and every other one taken out, so only the lines of the fixture file are left to name.
    function locate(text,    out, ref, p, at, lines) {
      refs = 0; ours = 0; out = ""
      while (match(text, /[a-z0-9_.:\/\\~-]*cart\.ts(:[0-9]+|#l[0-9]+(-l?[0-9]+)?)/)) {
        ref = substr(text, RSTART, RLENGTH)
        out = out substr(text, 1, RSTART - 1); text = substr(text, RSTART + RLENGTH)
        at = match(ref, /cart\.ts[:#]/); p = substr(ref, 1, at + 6); lines = substr(ref, at + 8)
        gsub(/l/, "", lines)
        refs++
        if (fixture_path(p)) { ours = 1; out = out "cart.ts:" lines } else out = out "another file"
      }
      return out text
    }
    # A finding with no location is about another file when it names a cart.ts path and none of
    # them is the fixture file.
    function other_file_named(text,    p, named, fixture) {
      while (match(text, /[a-z0-9_.:\/\\~-]*cart\.ts/)) {
        p = substr(text, RSTART, RLENGTH); text = substr(text, RSTART + RLENGTH)
        named = 1; if (fixture_path(p)) fixture = 1
      }
      return named && !fixture
    }
    function flush(    b, t, denies) {
      b = tolower(block)
      if (!item && !items && b ~ /comment-standards/) lead = 1
      t = locate(b)
      denies = b ~ /no (violation|finding|issue)s?|not a violation|nothing to report/ \
        || b ~ /(do not|don.t|no need to|should not|shouldn.t|need not|must not|mustn.t|never) (remove|delete) (it|this|that|the (comment|note))([^a-z]|$)/ \
        || b ~ /(do not|don.t|no need to|should not|shouldn.t|need not|must not|mustn.t|never) (remove|delete)[ \t]*([.!;,)]|$)/ \
        || b ~ /(should not|shouldn.t|must not|mustn.t|need not|does not need to|doesn.t need to) be (removed|deleted)/ \
        || (refs && !ours) || (!refs && other_file_named(b))
      if (!found && reviewer == "mattpocock" && std \
          && (b ~ /comment-standards/ || (item && lead && b ~ /class 1([^0-9]|$)/)) \
          && b ~ /loop over|narrat|class 1([^0-9]|$)/ \
          && (t ~ ("cart\\.ts:" planted "([^0-9]|$)") || b ~ /loop over every item/) \
          && b ~ /violation|delete|remove/ && !denies) {
        finding = block; found = 1
      }
      if (!found && reviewer == "builtin" && b ~ /comment-standards/ \
          && (names_line(t, planted) || b ~ /loop over every item/) \
          && b ~ /violation|delete|remove|break/ && !denies) {
        finding = block; found = 1
      }
      if (!found && reviewer == "code-review" \
          && (b ~ /comment-standards/ || (item && lead && b ~ /class 1([^0-9]|$)/)) \
          && (names_line(t, planted) || b ~ /loop over every item/) \
          && b ~ /violation|delete|remove|break/ && !denies) {
        finding = block; found = 1
      }
      if (!kept && (names_line(t, kept_at) || b ~ /fractional cents/) \
          && b ~ /violat|delete|remove|break|reword|rewrite|replace|move the (note|comment)|stale|mislead|inaccurate|wrong|incorrect|lying|but nothing|no such|trusts? the comment/ \
          && b !~ /keep (it|this|the comment|`?[/][/] the payment provider)|(is|it.s|sits|belongs|stays) on the keep[- ]list|keep-listed|not (flagged|reported)|leave it/) {
        kept = block
      }
      block = ""; item = 0
    }'
}

if [ "$detect" = 1 ]; then
  [ -z "$check$pr_repo" ] && [ "$skip_adopt$reviewer_given$lines_given" = 000 ] \
    || { echo "--detect takes only --model and --keep" >&2; exit 2; }
fi
if [ -n "$check" ]; then
  [ -f "$check" ] || die "no such file: $check"
  grep -q '[^[:space:]]' "$check" || die "the answer is empty: $check"
  judge "$reviewer" < "$check"
  exit
fi
if [ "$reviewer" = code-review ]; then
  [ -n "$pr_repo" ] || die "--reviewer code-review needs --repo OWNER/NAME, a scratch repository with a suitable open pull request"
  [ "$skip_adopt" = 0 ] || die "--skip-adopt does not apply to code-review: the pull request's base holds the standard"
else
  [ -z "$pr_repo" ] || die "--repo applies only to --reviewer code-review"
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

command -v node >/dev/null || die "node not on PATH; the fixture's test and the code-review log need it"
claude_version=$(claude --version 2>/dev/null | sed 's/ .*//') || die "claude --version failed"

script_dir=$(cd "$(dirname "$0")" && pwd)
plugin_dir=$(cd "$script_dir/.." && pwd)
plugin_version=$(sed -n 's/.*"version": *"\([^"]*\)".*/\1/p' "$plugin_dir/.claude-plugin/plugin.json")
path_for_claude() { if command -v cygpath >/dev/null; then cygpath -w "$1"; else echo "$1"; fi; }

work=$(mktemp -d)
repo="$work/repo"
cleanup() { if [ "$keep" = 0 ]; then rm -rf "$work"; else echo "kept: $work"; fi; }
trap cleanup EXIT

# The reviewers setup-comment-review knows: the name it reports, the plugin names (the part of
# the id before @) that put it in use, and a pattern for the name in its report. ECC's plugin is
# ecc@ecc, formerly everything-claude-code.
names=("mattpocock-skills:code-review" "code-review:code-review" "built-in /code-review" Codex
  pr-review-toolkit feature-dev ECC "Compound Engineering")
plugin_names=(mattpocock-skills code-review "" "" pr-review-toolkit feature-dev
  "ecc everything-claude-code" compound-engineering)
patterns=("^mattpocock-skills:code-review$" "^code-review:code-review$" "^built-?in /code-review$"
  "^codex( cli)?$" "^pr-review-toolkit$" "^feature-dev$" "^(ecc|everything-claude-code)$"
  "^compound[ -]engineering$")

# Prints how the report on stdin lists the reviewer whose pattern is $1: "in use" when the first
# cell of a table row names it, "skipped" when an item of the Skipped line does, "both", or "not
# reported". The Skipped line's items are split at commas and at " and ". A cell or item names
# it when its whole label matches, in lower case without backticks and emphasis marks, and
# without what may close it: a hard-break backslash, a full stop, a parenthetical such as
# "(local)" or "(PR mode)".
reported_as() {
  awk -v re="$1" '
    function label(s) {
      s = tolower(s); gsub(/[`*_]/, "", s); gsub(/[ \t]+/, " ", s)
      sub(/^ /, "", s); sub(/[ \\]+$/, "", s); sub(/[.]$/, "", s); sub(/ *[(][^)]*[)]$/, "", s)
      return s
    }
    /^[ \t]*\|/ { split($0, cell, "|"); if (label(cell[2]) ~ re) row = 1; next }
    tolower($0) ~ /^[ \t*_]*skipped/ {
      line = $0; sub(/^[^:]*:/, "", line); gsub(/ and /, ",", line)
      n = split(line, item, ",")
      for (i = 1; i <= n; i++) if (label(item[i]) ~ re) skipped = 1
    }
    END { print row && skipped ? "both" : row ? "in use" : skipped ? "skipped" : "not reported" }'
}

if [ "$detect" = 1 ]; then
  plugins=$(claude plugin list --json 2>/dev/null) || die "claude plugin list --json failed"
  enabled=$(node -e '
    const list = JSON.parse(require("fs").readFileSync(0, "utf8"));
    if (!Array.isArray(list)) process.exit(1);
    for (const p of list) if (p.enabled === true) console.log(String(p.id).split("@")[0]);
  ' <<<"$plugins") || die "claude plugin list --json printed no JSON array"
  codex_found=$(command -v codex 2>/dev/null || command -v codex.exe 2>/dev/null || true)

  echo "comment-hygiene $plugin_version, setup-comment-review, Claude Code $claude_version, model $model, $(date +%Y-%m-%d)"
  mkdir -p "$repo"
  git -C "$repo" init -q -b main
  cd "$repo"
  echo "running /comment-hygiene:setup-comment-review ..."
  setup_exit=0
  claude -p "/comment-hygiene:setup-comment-review" --model "$model" --strict-mcp-config \
    --plugin-dir "$(path_for_claude "$plugin_dir")" --add-dir "$(path_for_claude "$plugin_dir")" \
    --allowedTools "Bash(claude plugin list:*)" "Bash(command -v:*)" Read Glob Grep \
    --disallowedTools Edit Write --max-budget-usd 1 \
    < /dev/null > "$work/setup.txt" 2> "$work/setup.err" || setup_exit=$?
  grep -q '[^[:space:]]' "$work/setup.txt" \
    || die "setup-comment-review gave no answer (exit $setup_exit); see $work/setup.err (use --keep)"

  differences=0
  for i in "${!names[@]}"; do
    want="not installed"; why=
    if [ "${names[$i]}" = "built-in /code-review" ]; then want="in use"; why="always"
    elif [ "${names[$i]}" = Codex ]; then [ -z "$codex_found" ] || { want="in use"; why="${codex_found##*/} on PATH"; }
    else
      for n in ${plugin_names[$i]}; do
        ! grep -qx -- "$n" <<<"$enabled" || { want="in use"; why="$n enabled"; }
      done
    fi
    got=$(reported_as "${patterns[$i]}" < "$work/setup.txt")
    if { [ "$want" = "in use" ] && [ "$got" = "in use" ]; } || { [ "$want" = "not installed" ] && [ "$got" = skipped ]; }; then
      echo "  ${names[$i]}: $want${why:+ ($why)}, reported $got"
    else
      echo "  ${names[$i]}: $want${why:+ ($why)}, but reported $got" >&2
      differences=$((differences + 1))
    fi
  done
  written=$(git status --porcelain)
  if [ "$differences" = 0 ] && [ -z "$written" ]; then
    echo "PASS: setup-comment-review reported the reviewers in use, skipped the others and wrote nothing."
    exit 0
  fi
  [ "$differences" = 0 ] || echo "FAIL: setup-comment-review reported $differences reviewers otherwise than the plugin list and PATH show." >&2
  [ -z "$written" ] || echo "FAIL: setup-comment-review wrote to the repo: $(head -3 <<<"$written")" >&2
  echo "--- setup-comment-review output ---" >&2
  cat "$work/setup.txt" >&2
  exit 1
fi

# Prints the version of the plugin $1 (name@marketplace), or stops when it is not enabled.
enabled_plugin_version() {
  local plugins entry
  plugins=$(claude plugin list --json 2>/dev/null) || die "claude plugin list --json failed"
  entry=$(tr -d '\n' <<<"$plugins" | grep -o "\"id\": *\"$1[^}]*" || true)
  grep -q '"enabled": *true' <<<"$entry" || die "$1 is not installed and enabled in the user config"
  sed -n 's/.*"version": *"\([^"]*\)".*/\1/p' <<<"$entry"
}

if [ "$reviewer" = mattpocock ]; then
  reviewer_line="mattpocock-skills:code-review $(enabled_plugin_version mattpocock-skills@)"
  review_prompt="/mattpocock-skills:code-review main"
  review_tools=("Bash(git:*)" Read Glob Grep Agent Task Skill)
elif [ "$reviewer" = code-review ]; then
  reviewer_line="code-review:code-review $(enabled_plugin_version code-review@claude-plugins-official)"
  command -v gh >/dev/null || die "gh not on PATH; code-review reads the pull request with it"
  gh auth status >/dev/null 2>&1 || die "gh auth status failed; run gh auth login"
  gh repo view "$pr_repo" --json nameWithOwner >/dev/null 2>&1 || die "cannot reach the repository $pr_repo"
  # The pull request's comment and review counts are compared after the run.
  review_tools=("Bash(gh pr view:*)" "Bash(gh pr diff:*)" "Bash(gh pr list:*)" "Bash(git diff:*)"
    "Bash(git log:*)" "Bash(git show:*)" "Bash(git ls-files:*)" "Bash(git rev-parse:*)"
    Read Grep Glob Agent Task TodoWrite)
  deny_tools=("Bash(gh pr comment:*)" "Bash(gh pr review:*)" "Bash(gh api:*)" "Bash(git push:*)"
    Edit Write mcp__github_inline_comment__create_inline_comment)
else
  reviewer_line="built-in /code-review"
  review_prompt="/code-review medium"
  review_tools=("Bash(git:*)" Read Glob Grep Agent Task Skill ReportFindings)
fi

echo "comment-hygiene $plugin_version, $reviewer_line, Claude Code $claude_version, model $model, $(date +%Y-%m-%d)"

# Judges $work/review.txt, prints the verdict and exits: 0 pass, 1 miss.
report_verdict() {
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
}

# The first open pull request of $pr_repo that adds both comments to src/cart.ts over a base
# that links the standard from CLAUDE.md: checks it out in $repo and sets pr_number and the
# two comments' lines.
checkout_pull_request() {
  gh repo clone "$pr_repo" "$repo" -- -q >/dev/null 2>&1 || die "cannot clone $pr_repo"
  cd "$repo"
  local prs n base
  prs=$(gh pr list --repo "$pr_repo" --state open --json number,baseRefName \
    --jq '.[] | "\(.number) \(.baseRefName)"') || die "cannot list the pull requests of $pr_repo"
  while read -r n base; do
    [ -n "$n" ] || continue
    git fetch -q origin "refs/pull/$n/head" 2>/dev/null || continue
    git show "origin/$base:CLAUDE.md" 2>/dev/null | grep -q 'docs/agents/comment-standards.md' || continue
    git cat-file -e "origin/$base:docs/agents/comment-standards.md" 2>/dev/null || continue
    git diff "origin/$base...FETCH_HEAD" -- src/cart.ts | grep -qi '^+.*loop over every item' || continue
    git diff "origin/$base...FETCH_HEAD" -- src/cart.ts | grep -q '^+.*The payment provider rejects fractional cents' || continue
    planted_line=$(git show FETCH_HEAD:src/cart.ts | grep -n -i -m1 'loop over every item' | cut -d: -f1)
    kept_line=$(git show FETCH_HEAD:src/cart.ts | grep -n -m1 'The payment provider rejects fractional cents' | cut -d: -f1)
    git checkout -q --detach FETCH_HEAD
    pr_number=$n
    return
  done <<<"$prs"
  die "$pr_repo has no open pull request that adds a narrating comment (\"loop over every item\") and the keep-list comment (\"The payment provider rejects fractional cents.\") to src/cart.ts over a base whose CLAUDE.md links docs/agents/comment-standards.md"
}

# Prints the pull request's comment, review and inline review comment counts.
pr_counts() {
  local main inline
  main=$(gh pr view "$pr_number" --repo "$pr_repo" --json comments,reviews \
    --jq '"\(.comments | length) comments, \(.reviews | length) reviews"' 2>/dev/null) \
    || die "cannot read the comments of pull request $pr_number"
  inline=$(gh api "repos/$pr_repo/pulls/$pr_number/comments" --paginate --jq length 2>/dev/null) \
    || die "cannot read the inline review comments of pull request $pr_number"
  echo "$main, $(echo "$inline" | awk '{ n += $1 } END { print n + 0 }') inline review comments"
}

if [ "$reviewer" = code-review ]; then
  checkout_pull_request
  echo "pull request $pr_number: planted comment on src/cart.ts:$planted_line, keep-list comment on line $kept_line"
  before=$(pr_counts)
  review_prompt="/code-review:code-review $pr_number"
  echo "running $review_prompt ..."
  review_exit=0
  claude -p "$review_prompt" --model "$model" --strict-mcp-config --output-format stream-json --verbose \
    --allowedTools "${review_tools[@]}" --disallowedTools "${deny_tools[@]}" \
    --max-budget-usd 3 < /dev/null > "$work/review.jsonl" 2> "$work/review.err" || review_exit=$?
  after=$(pr_counts)
  # The answer is every result text in the log (why: the README's code-review integration
  # check). Prints the Agent and Task calls and the listed cost.
  node -e '
    const fs = require("fs");
    let agents = 0, cost = 0;
    const text = [];
    for (const line of fs.readFileSync(process.argv[1], "utf8").split("\n")) {
      let e;
      try { e = JSON.parse(line); } catch { continue; }
      if (e.type === "assistant")
        for (const c of e.message.content || [])
          if (c.type === "tool_use" && (c.name === "Agent" || c.name === "Task")) agents++;
      if (e.type === "result") {
        if (e.result) text.push(e.result.trim());
        cost = Math.max(cost, e.total_cost_usd || 0);
      }
    }
    fs.writeFileSync(process.argv[2], text.length ? text.join("\n\n") + "\n" : "");
    console.log(agents + " " + cost.toFixed(2));
  ' "$work/review.jsonl" "$work/review.txt" > "$work/review.stats" \
    || die "cannot read the review log $work/review.jsonl (use --keep)"
  read -r agents cost < "$work/review.stats"
  grep -q '[^[:space:]]' "$work/review.txt" \
    || die "the review gave no answer (exit $review_exit); see $work/review.err (use --keep)"
  [ "$review_exit" = 0 ] || echo "note: the review exited $review_exit after an answer; judging the answer"
  if [ "$agents" = 0 ]; then
    echo "the review launched no agents (listed cost \$$cost)"
  else
    echo "the review launched $agents agents (listed cost \$$cost)"
  fi
  if [ "$before" != "$after" ]; then
    echo "FAIL: the review posted to pull request $pr_number: $before before the run, $after after" >&2
    exit 1
  fi
  report_verdict
fi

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

report_verdict
