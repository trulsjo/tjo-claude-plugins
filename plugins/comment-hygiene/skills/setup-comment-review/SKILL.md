---
name: setup-comment-review
description: Connect the repo's code reviewers to the comment standard - find the reviewers in use (enabled Claude Code plugins, Codex, the built-in /code-review) and report for each whether the standard at docs/agents/comment-standards.md reaches it. Use when the user wants code reviews or a code reviewer to check comments or apply the comment standard. Not for running a review.
---

# setup-comment-review

Finds the **reviewers** in use and reports, per reviewer, whether the comment standard at `docs/agents/comment-standards.md` reaches it: **tested**, **documented** or **not covered**. Reviewers that are not installed are listed as **skipped**. This version is **read-only**: it writes no file, edits nothing and runs no command that changes anything.

It never suggests installing a plugin or any other tool. A reviewer that is not installed is only listed as skipped; do not recommend it, and do not use the word "install" about plugins in the answer.

## Steps

1. **Read the plugin list.** Run `claude plugin list --json` with the Bash tool. The list is **unreadable** when Bash is not available or the call is refused, the command is not found, it exits non-zero, or its output is not a JSON array. Do not look for the list any other way: not in config files, not in settings, not with Glob. Done when you hold the parsed array, or know the list is unreadable.

2. **When the list is unreadable, ask and stop.** Ask the user which of the reviewers in [Reviewers](#reviewers) they use, naming each one, and say that the built-in `/code-review` is always included. End the turn with that question; report nothing else yet. When the user answers, take the reviewers they named as installed, all others as not installed, and go on with step 4. Done when the question is asked, or the list was readable.

3. **Find the reviewers in use.** A plugin counts only when its entry has `"enabled": true`; a disabled plugin counts as not installed. Match each reviewer by the part of `id` before `@`, as [Reviewers](#reviewers) gives it. Codex counts when `command -v codex` finds it. The built-in `/code-review` always counts. Done when each reviewer in the table is either in use or not installed.

4. **Check what each reviewer reads.** Read `docs/agents/comment-standards.md`, `CLAUDE.md`, `AGENTS.md` and `CODING_STANDARDS.md` where they exist, with Read or Glob. A file **reaches** the standard when the doc exists and the file mentions `docs/agents/comment-standards.md`. For each reviewer in use, apply its hook from the table: when the hook reaches the standard, the reviewer gets the table's status; otherwise it is **not covered**. Done when every reviewer in use has a status.

5. **Report** in chat, in the [format](#report). Done when every reviewer in the table appears once, either with a status or as skipped.

## Reviewers

Statuses come from the measurements of 2026-11-22 (Claude Code 2.1.330; Codex 0.171.0) and the source reads behind them, recorded in the spec, https://github.com/trulsjo/tjo-claude-plugins/issues/26. **tested** means a run with the standard linked reported the planted comment; **documented** means the reviewer's source says it reads that file, and it was not run.

| Reviewer | Plugin id before `@` | Hook: reached when | Status when reached |
|---|---|---|---|
| `mattpocock-skills:code-review` | `mattpocock-skills` | its standards search: the doc exists | tested |
| `code-review:code-review` | `code-review` | `CLAUDE.md` reaches it | tested |
| Built-in `/code-review` (local) | always in use | `CLAUDE.md` reaches it; it does not read `REVIEW.md` | tested |
| Codex | `codex` on `PATH` | `AGENTS.md` reaches it | tested |
| `pr-review-toolkit` | `pr-review-toolkit` | `CLAUDE.md` reaches it | documented |
| `feature-dev` | `feature-dev` | `CLAUDE.md` reaches it | documented |
| ECC (PR mode) | `everything-claude-code` | `CLAUDE.md` reaches it | documented |
| Compound Engineering | `compound-engineering` | `CODING_STANDARDS.md` reaches it when that file exists; with none, `CLAUDE.md` or `AGENTS.md` does | documented |

`/code-review ultra` has no documented hook, so no file can be said to reach it.

## Report

```
Comment standard: docs/agents/comment-standards.md (<present | missing>)

| Reviewer | Reads | Status |
|---|---|---|
| <reviewer in use> | <the hook file, or "standards search"> | <tested | documented | not covered> |

Skipped (not installed): <reviewers not in use, comma-separated, or "none">
/code-review ultra: no documented hook.
Nothing was changed.
```

When the doc is missing, every reviewer is not covered; say that `/comment-hygiene:adopt-comment-standard` puts it in place.
