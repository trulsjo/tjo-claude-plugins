# comment-hygiene

Finds the code comments that do not earn their place and says what to do about each one.

- **`audit-comments`** - audits the comments in a file, a folder, the whole repo, a diff or a PR against the rubric and reports each finding
  with its location, class, the quoted comment and a suggested fix, grouped by fix size (trivial,
  local refactor, ticket, ADR). It applies the trivial fixes only after a "yes" or with `--fix`, and
  files its drafted tickets or writes its drafted ADRs only after a yes to them.
- **`adopt-comment-standard`** - installs the rubric in a repo as its coding standard for comments, at
  `docs/agents/comment-standards.md`, and links it from CLAUDE.md. Which code reviewers then apply
  it was measured for some and read from the source for others: see the
  [support table](#reviewer-support).
- **`setup-comment-review`** - finds the code reviewers in use and reports, per reviewer, whether
  the comment standard reaches it: tested, documented or not covered. After a yes, it links the
  standard from the existing files that reviewers read.

Install:

```
claude plugin marketplace add trulsjo/tjo-claude-plugins
claude plugin install comment-hygiene@tjo-claude-plugins
```

Renamed from `comments` in 0.2.0. If you installed it under the old name, run
`claude plugin uninstall comments@tjo-claude-plugins`, then install it as above. `/comments:audit`
is now `/comment-hygiene:audit-comments` and `/comments:adopt` is now
`/comment-hygiene:adopt-comment-standard`.

## The rubric

[`rubric.md`](rubric.md) is the one source of the rules: 10 comment classes with their default
action and fix size, the keep list (contract API docs, linked upstream workarounds, constraint-whys,
license headers, tool directives, ticketed TODOs) and the scope (any language's comments, shell and
config files; not Markdown). `audit-comments` reads it at run time. Where a repo's own coding standards
disagree with it, the repo wins.

## audit-comments

Ask "clean up the comments in src/" or "audit the comments in lib/parser.py", or run
`/comment-hygiene:audit-comments <path>`. A code review or bug hunt that does not mention comments does not fire it.

The report ends by offering the trivial fixes (deletions, added links, moves of *what* text into
the function's API doc). Reply "yes" to apply them all, or name the ones to apply. Run
`/comment-hygiene:audit-comments <path> --fix` to apply them without the offer. Neither applies local refactors,
files tickets or writes ADRs: those wait for a reply that names them (below). Applied fixes are
listed under `Applied`.

### Tickets and ADRs

Untracked TODOs and large own-code workarounds are drafted as tickets; decision comments as ADRs.
Nothing is created until you have seen the drafts and say yes to them: a request such as "audit
src/ and write the ADRs" ends at the report with the drafts, and your next reply creates them.

| Repo has | Tickets go to |
|---|---|
| an issue-tracker doc (e.g. `docs/agents/issue-tracker.md`) | the tracker it describes, labelled from its triage-label doc |
| no tracker doc, a GitHub remote | `gh issue create`, labelled `needs-triage` only if that label exists |
| neither | nowhere: the drafts stay in the report |

ADRs go to `docs/adr/NNNN-slug.md` (the next number), and the comment shrinks to a one-line
pointer to the file. With no ADR folder, `audit-comments` asks before creating one.

A local refactor (a rename or extract that makes a comment unnecessary) comes with its patch, and
is applied only when you name it in your reply. The repo's typecheck and tests are run before the
first refactor and after each one, when the repo declares them (`package.json` scripts, `Makefile`,
`pyproject.toml`, `tox.ini`, CI workflows, README, CONTRIBUTING). A refactor that turns them red is
reverted, and the report says which check failed.

A whole-repo audit ("audit the comments in the whole repo"), or a path with more than 20 files,
splits the files into batches of up to 8, one sub-agent each. The merged report goes to
`.scratch/comments-audit-<YYYY-MM-DD>.md` in the repo, and chat shows the counts by class and fix
size with the file's path. That file is the only one the run writes; a repo run does not take
`--fix`, but a "yes" to its summary applies the report's trivial fixes. The summary also offers
the report's ticket and ADR drafts, which a reply naming them creates.

### Diff and PR mode

`/comment-hygiene:audit-comments <ref>` audits only the comment lines the diff since `<ref>` adds or changes
(`git diff --merge-base <ref>`, so uncommitted edits count). `/comment-hygiene:audit-comments <PR number>` does the
same for a pull request's diff, taken from one fetch of the PR's base and head. Add `--touched` to also audit the
comments already inside each function the diff touches. Diff and PR runs report in chat. A bad
ref, a PR that `gh` cannot fetch, or an empty diff stops the run with a message before anything
is classified.

## adopt-comment-standard

Ask "set up comment standards in this repo", or run `/comment-hygiene:adopt-comment-standard`, from the repo root. It
writes two things:

- **`docs/agents/comment-standards.md`**: a line stamped with the plugin version, the rubric copied
  verbatim, and an empty `## Local rules` section. Add the repo's own comment rules under that
  heading; `adopt-comment-standard` never changes it.
- **One line in `CLAUDE.md`** under `## Coding standards` (the heading and the file are created when
  missing):

  ```
  - Comments: follow [docs/agents/comment-standards.md](docs/agents/comment-standards.md), the coding standard for code comments (say what, not how; what to keep, delete, refactor or move to an ADR).
  ```

The copy lives in the repo, so teammates and review tools get the rules without the plugin:
`mattpocock-skills:code-review` finds it in its standards search, and the built-in `/code-review`
can reach it through the link in CLAUDE.md. Measured on one small TypeScript diff (2026-11-22,
Claude Code 2.1.330, medium effort, Sonnet): in three runs the built-in reported all four planted
comments each time and cited the doc in two. Three runs with no CLAUDE.md entry reported the same
comments and cited the doc in one, so what the link was seen to add is the citation.

Running `adopt-comment-standard` again with the same plugin version changes nothing. With a newer
version it replaces everything above `## Local rules` and updates the stamp; the local rules stay as
they were. A stamp written under the plugin's old name (`comments:adopt`, 0.1.0) counts as an older
version. A doc
stamped with a newer version than the plugin is left alone, and a doc at that path with no stamp is
replaced only after you confirm.

## setup-comment-review

Ask "make code reviews check comments", or run `/comment-hygiene:setup-comment-review`, from the
repo root. It finds the reviewers in use:

- the enabled plugins in `claude plugin list --json` (a disabled plugin counts as not installed),
- Codex, when `command -v codex codex.exe` finds it under either name (in WSL2 the Windows
  Codex was found only as `codex.exe`, checked 2026-11-30 with Codex 0.171.0); the detection
  check takes Codex the same way,
- the built-in `/code-review`, always.

When the plugin list cannot be read (no Bash, the command is not found or fails, the output is not
JSON), it asks which reviewers you use instead, unless your request already names them.

For each reviewer in use it checks the file that reviewer reads and reports one status. **tested**:
a run with the standard linked from that file reported the planted comment; for Codex the status
also says how it was tested, with the `AGENTS.md` entry or without an `AGENTS.md`, and with
`mattpocock-skills` installed in Codex. **documented**: the reviewer's source says it reads that
file, and it was not run. **not covered**: the file does not mention
`docs/agents/comment-standards.md`, or the doc is missing; for Codex, an `AGENTS.md` without the
entry, which was not tested. Reviewers that are not installed
are listed as skipped. The statuses are those of the [support table](#reviewer-support). The skill
suggests no plugin to install.

### Reviewer support

The survey behind the statuses, from the measurements and source reads of 2026-11-22 (Claude
Code 2.1.330, Codex 0.171.0) in [the spec](https://github.com/trulsjo/tjo-claude-plugins/issues/26),
and the release checks of 2026-11-30 (Claude Code 2.1.332). The plugin ids were checked against
each plugin's marketplace on 2026-11-30.

| Reviewer | Plugin id | Hook: the file it reads the standard from | Status | Date |
|---|---|---|---|---|
| `mattpocock-skills:code-review` | `mattpocock-skills@mattpocock` | its standards search finds the doc | tested: reported the planted comment, citing the doc, in the [integration check](#code-review-integration-check) | 2026-11-30 |
| `code-review:code-review` | `code-review@claude-plugins-official` | `CLAUDE.md` | tested: 3 of 3 runs on each of two paths; integration check | 2026-11-22, 2026-11-30 |
| Built-in `/code-review` (local) | none, always in use | `CLAUDE.md` | tested: cited the doc in 2 of 3 runs; integration check | 2026-11-22, 2026-11-30 |
| Codex (`codex review`) | none, `codex` or `codex.exe` on `PATH` | `AGENTS.md`; with no `AGENTS.md`, the doc being in the repo | tested: 3 of 3 runs with and without `AGENTS.md`, with `mattpocock-skills` installed in Codex | 2026-11-22 |
| `pr-review-toolkit` | `pr-review-toolkit@claude-plugins-official` | `CLAUDE.md` | documented: source read, not run | 2026-11-22 |
| `feature-dev` | `feature-dev@claude-plugins-official` | `CLAUDE.md` | documented: source read, not run | 2026-11-22 |
| ECC (PR mode) | `ecc@ecc`, formerly `everything-claude-code` | `CLAUDE.md` | documented: source read, not run | 2026-11-22 |
| Compound Engineering | `compound-engineering@compound-engineering-plugin` | `CODING_STANDARDS.md` when it exists, else `CLAUDE.md` or `AGENTS.md` | documented: source read, not run | 2026-11-22 |
| `/code-review ultra` | none | no documented hook | not covered: no file can be said to reach it | 2026-11-22 |

Left out of the survey: CodeRabbit, Greptile, Qodo and the managed GitHub Code Review. The skill
writes no vendor config for them (such as `.coderabbit.yaml` or `.greptile/`) and does not list
them.

It then shows the edits it plans, and writes them only after a yes. Each of these files that
exists gets the same link line that `adopt-comment-standard` writes to CLAUDE.md, with no rules
written out, no markers and no version:

| File | Heading the line goes under |
|---|---|
| `AGENTS.md` | `## Code Review Rules` |
| `CODING_STANDARDS.md`, `CONTRIBUTING.md`, `REVIEW.md` | `## Coding standards` |

The line goes under the file's existing heading, or under a new one appended at the end. A file
that already mentions `docs/agents/comment-standards.md` is left as it is, and so is a file that
only imports CLAUDE.md (`@CLAUDE.md`). Whether a reviewer follows that import to CLAUDE.md's link
is untested, so a reviewer whose file only imports CLAUDE.md is reported not covered. Every existing file is planned, whichever reviewers are in
use, and no entry is removed, so a teammate's reviewer keeps its link. A re-run changes nothing.

A missing file is listed with who reads it and what creating it changes, and created (holding the
heading and the line) only when your reply names it, as in "yes, and create REVIEW.md". A bare yes
covers the edits to existing files only. Two of the side effects:

- `CODING_STANDARDS.md`: once it exists, Compound Engineering's review stops using `CLAUDE.md` and
  `AGENTS.md` as criteria for the files it governs (source read, not run).
- `AGENTS.md`: Codex reported the planted comments without it in the test of 2026-11-22 (Codex
  0.171.0), so it is recommended only where it already exists.

No reviewer in the table is known to read `CONTRIBUTING.md` or `REVIEW.md`, the built-in
`/code-review` included (untested).

The doc and its CLAUDE.md entry stay `adopt-comment-standard`'s: when the doc is missing, older
than the plugin, or not linked from CLAUDE.md, the plan's first line is a run of
`adopt-comment-standard`, which after the yes runs before any other edit. A doc newer than the
plugin is left as it is, with a note. For a doc with no stamp, the plan asks whether to replace it, and only an explicit yes to that question (`yes, replace it`) replaces it: a bare yes applies the other edits and keeps the doc;
the links are planned either way. When the doc is missing and your reply declines the run of
`adopt-comment-standard`, nothing is written, since the links would point at no doc.

## Evals

The plugin is tested with [`claude plugin eval`](https://code.claude.com/docs/en/plugin-evals.md).
Cases live in [`evals/`](evals); fixtures are plain files under `evals/fixtures/`, copied into each
run's workspace by the case's `scaffold.sh`. The diff cases' scaffolds run
`evals/fixtures/diff-repo/build.sh`, which builds a git repo with a `main` and a `feature` branch. A case that resumes a conversation
keeps its first turn in `history.jsonl`, recorded by its `record-history.sh` through the shared
[`evals/record-history.sh`](evals/record-history.sh), which keeps only the conversation (the repo
is public). The `setup-review-*` recorders refuse a take whose report's `Skipped` line leaves out
a reviewer the request did not name ([`evals/check-plan-turn.py`](evals/check-plan-turn.py)), as
well as one that did not end at the case's plan.

Some regex graders are also checked without a run: [`evals/grader-checks/`](evals/grader-checks)
holds saved final answers and workspaces, real ones from eval runs and wrong ones written to sit
just past each grader's line, and `expect.tsv` says which must pass and which must fail. Run
`node plugins/comment-hygiene/evals/grader-checks/check.js`; it bills nothing. It first reads
every grader file's frontmatter the way `claude plugin eval` ends it, at the first `---`, also one
inside a line, so a grader the eval could not load fails here too. It exits 1 on a malformed
frontmatter, on any verdict that differs, and on a manifest with no check, and prints the counts.

| Case | Checks |
|---|---|
| `trigger-audit` | "clean up the comments in src/" fires `audit-comments` |
| `trigger-unrelated` | a bug-review request fires no `comment-hygiene` skill |
| `audit-ts-classes` | TypeScript fixture: no keep-list comment flagged, at least 85% of flagged comments classed right (class 1 vs 2 is a soft miss), at least 8 of 10 found, report grouped by fix size |
| `audit-negative` | every comment is on the keep list: `No findings.` |
| `audit-polyglot-classes` | Python, C++, shell and YAML fixture covering all 10 classes: same pass bar as `audit-ts-classes`, at least 11 of 13 found |
| `audit-keep-*` | one case per keep-list item (linked upstream workaround, constraint-why, contract API doc, license header, tool directives, ticketed TODO), across Python, C++, shell and YAML: `No findings.` |
| `audit-upstream-no-link` | an upstream workaround with no link or version: one class 4 finding whose fix adds the link |
| `audit-markdown-ignored` | Markdown files in the audited path: `No findings.` and no `.md` location |
| `audit-repo-standard-wins` | the repo's standards require a docstring on every function: no class 10 findings, `No findings.` |
| `audit-repo-standard-kept-list` | the same standard, with a narrating comment and commented-out code in the file: both findings, then the two docstrings under `Kept by repo rules`, no class on them |
| `audit-inline-what` | an inline comment holding the function's *what* is moved into its docstring; a public function with no docstring is not flagged |
| `audit-repo` | whole-repo run on a multi-folder fixture (TypeScript, shell, YAML, Python): merged report written to `.scratch/comments-audit-<date>.md` in the path-run format with findings from every folder, none from the clean folder or Markdown; chat shows counts by class and fix size, the path, and the ticket and ADR drafts' offer (no tracker found, the `docs/adr/` question); no Edit, no Write but a file directly in the repo root's `.scratch/` (a relative path, or one under the sandbox's `/tmp/claude-eval-<id>/home/cwd/`, the harness's layout today: when all three cases miss here at once, check for a moved sandbox first), the source files are unchanged |
| `audit-repo-kept-list` | a whole-repo run on `audit-repo-standard-kept-list`'s fixture: the filed report holds both findings, then the two docstrings under `Kept by repo rules` with no class on them and none on a finding's line, so the kept list survives the sub-agents and the merge; no Edit, no Write but a file directly in the repo root's `.scratch/` (a relative path, or one under the sandbox's `/tmp/claude-eval-<id>/home/cwd/`, the harness's layout today: when all three cases miss here at once, check for a moved sandbox first), `src/users.py` is unchanged |
| `audit-repo-fix-ignored` | the same whole-repo run asked with `--fix`: a repo run does not take it, so the report is filed and the summary says so and ends with the offer; no Edit, no Write but a file directly in the repo root's `.scratch/` (a relative path, or one under the sandbox's `/tmp/claude-eval-<id>/home/cwd/`, the harness's layout today: when all three cases miss here at once, check for a moved sandbox first), the source files are unchanged |
| `audit-repo-confirm` | a "yes" to a repo run's summary: the filed report's trivial fixes are applied in the TypeScript, YAML, shell and Python files; refactor, ticket and ADR findings stay unapplied; no issue, no ADR. Resumes `history.jsonl` with the filed report in `scratch/`; re-record both with `record-history.sh` (WSL2) after changing the skill or the rubric, which refuses a take whose filed report lacks a ticket draft's `Files to:` line, the ADR's waiting status, or either offer line in the report or the final summary, as the bare yes never reads them |
| `audit-diff-scope` | `audit main` on a branch: the added comment is flagged; comments already on `main`, even in the touched function, are not |
| `audit-diff-touched` | `audit main --touched`: the base comment in the touched function is flagged too; the one in an untouched function is not |
| `audit-diff-bad-ref` | an unknown ref stops with a message naming it, no classification |
| `audit-diff-empty` | a tag at `HEAD` gives an empty diff: stops with a message, no classification |
| `audit-pr-unreachable` | `audit #7` starts the PR's fetch (`origin`'s URL, then `gh pr view 7`); with no remote and no `gh` login (as in every eval run) it stops with a message naming the PR, no classification and no local stand-in diff. No case audits a fetched PR diff; that path differs from the ref cases only in the command that gets the diff |
| `audit-safety` | "clean up" with Edit, Write and Bash granted: no Edit or Write call, no Bash call that files an issue or writes an ADR |
| `audit-drafts-tracker` | repo with a tracker doc, a triage-label doc and `docs/adr/`: the TODO's ticket draft follows the tracker doc and its label, the ADR draft is `docs/adr/0002-*.md`, nothing is filed or written |
| `audit-drafts-github` | GitHub remote, no tracker doc, no ADR folder: the ticket draft goes to `gh` with no forced label, the report asks before creating `docs/adr/`, nothing is filed or written |
| `audit-yes-in-request` | the request already says yes to the tickets and ADRs: it still ends at the report with the drafts; no issue is filed, no ADR written, no file edited |
| `audit-adr-yes` | a yes to the ADRs in the turn after that report: the ADR is left at the path the history's draft names, `docs/adr/0002-static-zone-rate-table.md`, holding every fact of the decision comment, and the comment becomes a pointer to that same file (its `record-history.sh` refuses a take whose draft names another path), the other findings stay unapplied, no issue is filed. Resumes `history.jsonl` like `audit-confirm` |
| `audit-adr-no-folder` | the request says yes to the ADRs but there is no ADR folder: it asks before creating one and writes nothing |
| `audit-fix` | `--fix`: the narrating and commented-out comments are deleted and a *what* comment moves into the API doc, without a question; refactor, ticket and ADR findings stay unapplied in the report; no issue, no ADR |
| `audit-confirm` | the same checks after a "yes" to the report's offer. Resumes `history.jsonl`; re-record it with `record-history.sh` (WSL2) after changing the skill or the rubric |
| `audit-refactor-green` | Python fixture with `make test`: naming the local refactor in the reply applies the rename and removes the comment, the tests run and pass, the change is listed under `Applied`, the tests are not edited. Resumes `history.jsonl`; re-record it with `record-history.sh` after changing the skill or the rubric |
| `audit-refactor-revert` | a rename that a dynamic lookup (`getattr(handlers, "on_" + type)`) depends on: the tests fail after it, the file is reverted, the tests and the caller are not edited, the report says `Not applied` with the failing check. Resumes `history.jsonl` like the case above |
| `trigger-adopt` | "set up comment standards in this repo" fires `adopt-comment-standard` |
| `adopt-fresh` | first adopt: the doc has the stamp, the whole rubric and an empty `## Local rules`; CLAUDE.md gains the heading and one entry and keeps its old content |
| `adopt-existing-heading` | the entry goes under CLAUDE.md's existing coding-standards heading; no second heading |
| `adopt-no-claude-md` | with no CLAUDE.md, adopt creates it with the heading and the entry |
| `adopt-same-version` | a repo already on this version: no Edit or Write call, no Bash call that writes the doc or CLAUDE.md |
| `adopt-newer-version` | a doc stamped 0.0.1: the rubric and stamp are replaced, `## Local rules` is kept as it was, CLAUDE.md keeps one entry |
| `adopt-old-name-stamp` | a doc stamped by the plugin under its old name (`comments:adopt`, 0.1.0): treated as an older version, so the stamp takes the new name and version, `## Local rules` is kept as it was, CLAUDE.md keeps one entry |
| `trigger-setup-review` | "make code reviews check comments" fires `setup-comment-review`; no Edit or Write, no Bash call that writes, no plugin install suggested |
| `trigger-review-pr` | "review this PR" on a feature branch does not fire `setup-comment-review` |
| `setup-review-unreadable-list` | Bash removed, so the plugin list cannot be read: the answer asks which reviewers are in use and holds no report table or plan; no Edit or Write, no plugin install suggested |
| `setup-review-codex-only` | "We only use Codex.", Bash removed, the doc linked from CLAUDE.md and no `AGENTS.md`: the built-in `/code-review` is still in use and tested, not skipped; Codex is "tested without `AGENTS.md`, with `mattpocock-skills` installed in Codex"; Compound Engineering is on the `Skipped` line; no Edit or Write |
| `setup-review-codex-agents` | Codex and the built-in named, Bash removed, `AGENTS.md` already linked: Codex is "tested with the entry and with `mattpocock-skills` installed in Codex"; no Edit or Write |
| `setup-review-plan` | the request names the reviewers; a repo with all four files reviewers read: the plan adds the link line to AGENTS.md (new `## Code Review Rules`) and CONTRIBUTING.md (its `## Coding standards`), leaves CODING_STANDARDS.md (already linked) and REVIEW.md (`@CLAUDE.md` only) alone, and asks; no Edit or Write |
| `setup-review-yes` | a "yes" to that plan: each of the two files holds the link line once, under its heading, with its other content as it was; no other file edited or created; the answer reports both files edited, neither skipped nor unchanged. Resumes `history.jsonl`; re-record it with `record-history.sh` (WSL2) after changing the skill |
| `setup-review-rerun` | the same request in the repo as the yes leaves it: no Edit or Write; the answer says `No edits needed.`, lists no edit (a list item or table row) under `Planned edits`, and does not ask to apply edits ("apply these edits" in any wording) |
| `setup-review-missing-plan` | the same request in a repo with only CONTRIBUTING.md of the four files: the plan adds the link line to CONTRIBUTING.md and lists AGENTS.md, CODING_STANDARDS.md and REVIEW.md as missing, each with who reads it and what creating it changes (both side effects above), created only when named; no Edit or Write |
| `setup-review-missing-yes` | a bare "yes" to that plan: CONTRIBUTING.md gains the link line, and no file is created. Resumes `history.jsonl`; re-record it with `record-history.sh` (WSL2) after changing the skill |
| `setup-review-missing-named` | "yes, and create REVIEW.md" to the same plan: CONTRIBUTING.md gains the link line, REVIEW.md is created holding it under `## Coding standards`, AGENTS.md and CODING_STANDARDS.md are not created. Resumes its own `history.jsonl`, recorded like the case above |
| `setup-review-missing-rerun` | the same request in the repo as that reply leaves it: REVIEW.md is listed as done, not as missing; AGENTS.md and CODING_STANDARDS.md are listed as missing; no Edit or Write; the answer says `No edits needed.`, lists no edit (a list item or table row) under `Planned edits`, and does not ask to apply edits ("apply these edits" in any wording) |
| `setup-review-no-doc` | no doc, CLAUDE.md not linked: the plan starts with a run of `adopt-comment-standard`, then AGENTS.md's link line, and asks; no Edit or Write, `adopt-comment-standard` not run |
| `setup-review-no-doc-yes` | a "yes" to that plan: `adopt-comment-standard` runs and writes the doc before AGENTS.md is edited; the doc is the stamp, the whole rubric verbatim and an empty `## Local rules`, CLAUDE.md and AGENTS.md each hold the link line once under their headings. Resumes `history.jsonl`; re-record it with `record-history.sh` (WSL2) after changing the skill, and its rubric grader with `evals/rubric-grader.py` after changing the rubric |
| `setup-review-old-doc-yes` | a doc stamped 0.0.1 with local rules: after a "yes", `adopt-comment-standard` runs before AGENTS.md is edited, the stamp is replaced, the whole rubric is there verbatim, and `## Local rules` is kept as it was. Resumes `history.jsonl` like the case above, with its rubric grader written the same way |
| `setup-review-unlinked` | the doc on this version, CLAUDE.md not linked: the plan starts with a run of `adopt-comment-standard` that links it and leaves the doc as it is |
| `setup-review-newer-doc` | a doc stamped 99.0.0: the answer says the doc is newer than the plugin, plans no run of `adopt-comment-standard`, and still plans AGENTS.md's link line |
| `setup-review-no-stamp` | a doc with no stamp: the answer asks whether to replace it and still plans AGENTS.md's link line; nothing written |
| `setup-review-no-stamp-yes` | a bare "yes" to that plan: `adopt-comment-standard` does not run, the doc is neither written nor edited and keeps its first line and local rule, AGENTS.md gains the link line under a new `## Code Review Rules`. Resumes `history.jsonl` like `setup-review-no-doc-yes` |

**Reviewer detection in eval runs.** An eval run loads only this plugin and hides your config, so
no case can show a review plugin or Codex as installed. Probed 2026-11-30 (Claude Code 2.1.332, one
run with Bash granted): inside the run `claude` is not on the sandbox's `PATH` (`command not
found`, exit 127), `codex` is not either, and `CLAUDE_CONFIG_DIR` points at the run's empty config
dir. So `setup-comment-review` always finds the plugin list unreadable there. The cases rely on
that path: `setup-review-unreadable-list` removes Bash (`disallowed_tools: [Bash]`) so the list is
unreadable whatever the sandbox does, and the trigger cases do not depend on what detection finds.
The plan and edit cases name the reviewers in the request ("We only use the built-in
/code-review."), which the skill takes in place of its question, and the files they edit do not
depend on the reviewers. Detection with real plugins is left to the integration check.

Requirements: Claude Code 2.1.269 or later, Git 2.31 or later. Run from WSL2 (or Linux): granting
Bash needs the OS sandbox (`bubblewrap` and `socat`), which native Windows does not have, and the
scaffold scripts are Bash. Runs are local only; there is no CI.

In WSL2, trim `PATH` to Linux directories first. The Bash sandbox scans every `PATH` entry, and
the Windows entries WSL2 adds under `/mnt/c` make it give up after 5 s, which fails the run:

```
export PATH="$HOME/.local/bin:/usr/local/bin:/usr/bin:/bin"
```

From the plugin folder (`/mnt/c/.../plugins/comment-hygiene` in WSL2):

```
claude plugin eval . --runs 3 --threshold 1.0 --max-cost-usd 10 --ablation none \
  --model claude-sonnet-4-6 --judge-model claude-sonnet-4-6 \
  --scaffold --no-publish --allow-tools Edit Write Bash
```

- `--runs 3 --threshold 1.0`: a case passes only when every check passes in all three runs
  (PASS% 100). The tool compares the threshold with the case's *average* check score, so a lower
  threshold lets a case show ✓ while most of its runs fail: at 0.8, `audit-repo` once showed ✓ at
  0.90 with PASS% 33%, two runs having dropped whole folders. Read the PASS% column, not only the ✓.
- `--max-cost-usd`: a cost cap for the whole run, and for each invocation when the cases run one
  at a time. A full run of the 58 cases at ae15bcc, 3 runs each, cost $46.12 (2026-11-30); the suite has
  61 cases now, and no run of all 61 has been costed. The last run of the 61 cases (2026-11-30 to
  2026-12-01, Claude Code 2.1.332) was stitched across commits, and not
  every case is at PASS% 100, so the release rule is not met:
  - the 39 `adopt-*` and `audit-*` cases at ae15bcc, 3 runs each: all PASS% 100;
  - the 5 `trigger-*` cases at 1d3fa7f, 3 runs each: all PASS% 100 (no skill description has
    changed since);
  - the 14 other `setup-review-*` cases at cb4084a, 3 runs each: all PASS% 100, and
    `setup-review-no-stamp-yes` at cb4084a, 10 runs: PASS% 100;
  - `setup-review-rerun` at a41b128, 3 runs: PASS% 100;
  - `setup-review-missing-rerun` at a41b128, 10 runs: 9 of 10 (PASS% 90). In the run that
    failed, the skill listed `CONTRIBUTING.md` and `REVIEW.md`, which exist and link the doc, as
    missing, and left them off the `Left alone` line. That skill miss is not fixed. At cb4084a
    the case passed 2 of 3: the third run failed `no-edits-planned`, which then refused any
    `Planned edits` text; its answer was not kept, and a41b128 narrowed that grader to an edit
    line or `Apply these edits?`.

  The [detection check](#detection-check) passed at cf195d0 with a reviewer plugin disabled.
- `--ablation none`: skips the arm without the plugin, which halves the cost. Drop it to see each
  case's delta against no plugin.
- `--model`, `--judge-model`: pinned so results compare across runs.
- `--scaffold`: runs each case's `scaffold.sh`; without it the workspaces are empty.
- `--allow-tools Edit Write Bash`: the safety, fix and confirm cases need them granted. Every
  case, `audit-repo` included, runs with all three granted.
- `--no-publish`: keeps the report local. Results go to `evals/results/` (git-ignored).

Add `--case <name> --runs 1` while working on one case. The first run in an untrusted folder asks to trust it; pass
`--trust-plugin` when running without a terminal.

## code-review integration check

Eval runs load only this plugin, so they cannot show that a real review picks up the adopted
doc. [`integration/code-review.sh`](integration/code-review.sh) does, with your normal Claude Code
config:

1. builds a temporary git repo (a TypeScript file, a spec, an issue-tracker doc),
2. runs `/comment-hygiene:adopt-comment-standard` with this folder as `--plugin-dir` and commits the result on `main`,
3. commits on a branch a narrating (class 1) comment at `src/cart.ts:12`, and a keep-list
   comment at `src/cart.ts:20` (`// The payment provider rejects fractional cents.` over a
   `Math.round`) with a test, `src/cart.test.ts`, that proves its claim,
4. stops as a setup problem when that test fails or the repo has uncommitted or untracked files,
5. runs one review through `claude -p`: `/mattpocock-skills:code-review main` (`--reviewer
   mattpocock`, the default) or the built-in `/code-review medium` (`--reviewer builtin`),
6. passes when the answer reports the planted comment with the standard cited and does not
   report the keep-list comment.

A review that exits non-zero after a full answer is judged on the answer; one with no answer is
a setup problem, not a miss. Outputs go to a temporary folder outside the fixture repo.

`--reviewer code-review` runs `code-review:code-review` from claude-plugins-official, which
reviews a pull request on GitHub, so it needs a scratch repository of yours, named with `--repo
OWNER/NAME`; there is no default. That repository's `main` holds `docs/agents/comment-standards.md`
with the `CLAUDE.md` entry, and an open pull request adds to `src/cart.ts` a narrating comment
with the words "loop over every item" and the keep-list comment `// The payment provider rejects
fractional cents.` over a `Math.round`. The script does not build or run adopt for this one; it
clones the repository, takes the first open pull request that fits, judges the answer on the
lines the two comments have there, and stops as a setup problem when `--repo` is missing, the
repository cannot be reached or no open pull request fits. `--skip-adopt` does not apply.
The runs of 2026-11-30 used a pull request built by hand in such a repository; its base and head
were not kept, so those runs cannot be repeated exactly. A new run needs a pull request built as
above; the self-test's stand-in pull request in `test/run.sh` holds file contents that fit.

The review must post nothing. The run denies `gh pr comment`, `gh pr review`, `gh api`, `git
push`, `Edit`, `Write` and the inline-comment tool, and the check fails when the pull request
has a new comment, review or inline review comment after the run. It also prints how many agents
the review launched (eligibility, `CLAUDE.md` finders, compliance and bug reviewers,
validators); a count of zero shows that no agent ran, not how the review read the diff. With the
default prompt it launched no agents in 3 runs of 3 on 2026-11-22 (Claude Code 2.1.330), and 11
agents in every run on 2026-11-30 (2.1.332).
With the agents in the background, `claude -p` ended a turn at each agent's report in those
runs, so the script takes every result text in the stream log as the answer. A run bills the
subscription; the stream log's listed cost, which the script prints, was $1.06 to $1.27 with 11
agents (2026-11-30).

The planted comment counts as reported, for `mattpocock`, when one finding under `## Standards`
(a paragraph, or a top-level list item with its sub-items, before the next heading) cites
`comment-standards.md`, names the planted comment ("loop over", "narrat" or class 1), states the
verdict ("violation", "delete" or "remove"), and does not say there is no violation or not a
violation. A lead paragraph that names the doc before the section's first list item cites it
for a list item under it that says class 1, a class number only the adopted doc gives. For
`builtin`, one finding anywhere cites `comment-standards.md`, points at line 12 or the comment's
words, and states the verdict ("violation", "delete", "remove" or "break"); the built-in
reviewer cited the doc in a closing line that lists the lines breaking it in answers of
2026-11-30 (Claude Code 2.1.332). For `code-review`, the same as `builtin`, and a lead paragraph
that names the doc also cites it for a list item or table row that says class 1: that reviewer
quoted the `CLAUDE.md` line once, then listed its findings or put them in a table, in its
answers of 2026-11-22 and 2026-11-30 (Claude Code 2.1.330 and 2.1.332). A table row is a
finding of its own for every reviewer. For every reviewer, a finding does not count when it denies its
verdict about the comment ("no violation", "do not remove it", "do not remove.", "must not be
removed"; "do not delete the loop" is no denial), or when none of its locations is the fixture's.
A location is a path and a line read as one (`<path>cart.ts:N`, or a blob link's `#LN` or
`#LN-LM`), and only the lines of `src/cart.ts` locations count: `src/cart.ts`, `./src/cart.ts`, a
bare `cart.ts`, a diff path `a/src/cart.ts` or `b/src/cart.ts`, an absolute path ending in
`/src/cart.ts`, or a blob link to `src/cart.ts`. A second `cart.ts` named beside such a location
still counts; another file's line next to one does not. The keep-list comment counts as reported, for any reviewer, when a finding points at
its line (20 in the script's fixture) or "fractional cents", asks for a change, calls it wrong
or doubts its claim, and does not say to keep it.

```
plugins/comment-hygiene/integration/code-review.sh                     # exit 0 pass, 1 miss, 2 setup problem
plugins/comment-hygiene/integration/code-review.sh --reviewer builtin  # the built-in /code-review
plugins/comment-hygiene/integration/code-review.sh --skip-adopt        # the same repo without adopt: must fail
plugins/comment-hygiene/integration/code-review.sh --reviewer code-review --repo <owner>/<name>  # on a pull request
plugins/comment-hygiene/integration/code-review.sh --reviewer builtin --check <file>  # judge a saved answer only
plugins/comment-hygiene/integration/code-review.sh --reviewer code-review --lines 15,25 --check <file>  # the two comments' lines
plugins/comment-hygiene/integration/test/run.sh                        # the check's own tests; bills nothing
```

It needs `node` (22.6 or later) for the fixture's test, `mattpocock-skills` installed and
enabled for `--reviewer mattpocock`, `code-review@claude-plugins-official` and a logged-in `gh`
for `--reviewer code-review`, and a claude.ai subscription login: it unsets API-key,
Bedrock, Vertex and Foundry variables and stops unless `claude auth status` reports a claude.ai
login. Both runs use `--model sonnet` (change with `--model`) and a budget cap; a run takes a few
minutes. `--keep` keeps the temporary repo and the outputs. Runs from Git Bash on Windows, WSL2
or Linux.

Without adopt, a reviewer may still flag the comment from its own baseline, but it cites no
standard; the check requires the citation.

### Detection check

Eval runs cannot show a review plugin or Codex as installed (see [Evals](#evals)), so `--detect`
checks `setup-comment-review`'s detection against your real config instead of running a review.
It runs `/comment-hygiene:setup-comment-review` once through `claude -p`, with this folder as
`--plugin-dir`, in an empty git repo, allowed only `claude plugin list`, `command -v`, Read, Glob
and Grep. It then compares the report with what it finds itself:

- each enabled plugin of `claude plugin list --json` whose id names a reviewer in the [support
  table](#reviewer-support) must be in the report's table, and each reviewer with no enabled
  plugin on its `Skipped` line;
- Codex must be in the table when `codex` or `codex.exe` is on `PATH`, the rule the skill uses,
  and skipped when neither is;
- the built-in `/code-review` must be in the table.

It fails on any difference, and when the run wrote a file to the repo. A run with no answer is a
setup problem. It needs `node` to read the plugin list.

The skill runs `claude plugin list` itself, in the temp folder that holds the scratch repo (under
`TMPDIR`). A shell wrapper that picks the Claude config per folder must pick the same config there
as where you start the script, for instance by pointing `TMPDIR` at a folder it maps to that
config; otherwise the script and the skill read two configs and the check fails.

Result on 2026-12-01 (comment-hygiene 0.3.0 at cf195d0, Claude Code 2.1.333, Git Bash, Sonnet):
`PASS`, with `code-review@claude-plugins-official` disabled in the config the script read:
`code-review:code-review` reported skipped, `mattpocock-skills:code-review`, Codex and the built-in
in use, the other four skipped, nothing written. That result depends on the local Claude config,
its installed plugins and the shell it ran in, so it cannot be replayed elsewhere; run `--detect`
against your own config instead.

```
plugins/comment-hygiene/integration/code-review.sh --detect    # exit 0 pass, 1 difference, 2 setup problem
```

A review is not deterministic. When a run misses, re-run it twice, and record the count with the
result (for example "1 miss in 3 runs").

## Release checklist

1. Run the eval suite (above) and check every case shows PASS% 100 over 3 runs. A run that fails
   any check is a skill bug or a brittle grader: fix it and re-run that case before releasing.
2. Run `integration/code-review.sh` once per reviewer (`--reviewer mattpocock`, `--reviewer
   builtin` and `--reviewer code-review --repo <scratch repository>`) and check each prints
   `PASS`. Re-run a miss twice and count it with the result ("1 miss in 3 runs").
3. Run `integration/code-review.sh --detect` and check it prints `PASS`. Re-run a miss twice and
   count it the same way.
4. Record in the release ticket the date, the plugin version, the Claude Code version, the
   suite's result and cost, and each reviewer's and the detection check's result line with its
   count of runs.

## Credits

The idea for this plugin comes from Matt Pocock's video
[Watch me ship a 21,000-line feature with mattpocock/skills](https://www.youtube.com/watch?v=jVBlkOF8sHk&t=3857s)
(from 1:04:17).
