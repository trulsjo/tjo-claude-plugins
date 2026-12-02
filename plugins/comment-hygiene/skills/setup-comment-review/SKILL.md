---
name: setup-comment-review
description: Connect the repo's code reviewers to the comment standard - find the reviewers in use (enabled Claude Code plugins, Codex, the built-in /code-review), report for each whether the standard at docs/agents/comment-standards.md reaches it, and after a yes link the standard from the files reviewers read. Use when the user wants code reviews or a code reviewer to check comments or apply the comment standard, also when the standard is not in the repo yet, since this skill installs it after the user's yes. Not for running a review.
---

# setup-comment-review

Finds the **reviewers** in use and reports, per reviewer, whether the comment standard at `docs/agents/comment-standards.md` reaches it: **tested**, **documented** or **not covered**. Reviewers that are not installed are listed as **skipped**. It then shows the **plan**: first a run of `/comment-hygiene:adopt-comment-standard` when the [comment standard](#comment-standard) needs one, then the link line it would add to each existing file that reviewers read. Nothing is written until the user says yes to that plan.

It never suggests installing a plugin or any other tool. A reviewer that is not installed is only listed as skipped; do not recommend it, and do not use the word "install" about plugins in the answer.

## Steps

1. **Read the plugin list.** Run `claude plugin list --json` with the Bash tool. The list is **unreadable** when Bash is not available or the call is refused, the command is not found, it exits non-zero, or its output is not a JSON array. Do not look for the list any other way: not in config files, not in settings, not with Glob. Done when you hold the parsed array, or know the list is unreadable.

2. **When the list is unreadable, ask and stop**, unless the user has already named the reviewers they use, in the request or in an answer: then take the reviewers they named as installed, and the built-in `/code-review` too, which always counts even when they name only others; all others are not installed. Go on with step 4. Otherwise ask the user which of the reviewers in [Reviewers](#reviewers) they use, naming each one, and say that the built-in `/code-review` is always included. End the turn with that question; report nothing else yet. Done when the question is asked, the user's named reviewers are taken, or the list was readable.

3. **Find the reviewers in use.** A plugin counts only when its entry has `"enabled": true`; a disabled plugin counts as not installed. Match each reviewer by the part of `id` before `@`, as [Reviewers](#reviewers) gives it. Codex counts when `command -v codex codex.exe` prints a path, under either name: in WSL the Windows Codex was found only as `codex.exe` (checked 2026-11-30, Codex 0.171.0). The built-in `/code-review` always counts. Done when each reviewer in the table is either in use or not installed.

4. **Check what each reviewer reads.** Read `docs/agents/comment-standards.md`, `CLAUDE.md`, `AGENTS.md` and `CODING_STANDARDS.md` where they exist, with Read or Glob. A file **reaches** the standard when the doc exists and the file mentions `docs/agents/comment-standards.md`; a file that only imports `CLAUDE.md` does not mention it, so it does not reach it. For each reviewer in use, apply its hook from the table: when the hook reaches the standard, the reviewer gets the table's status; otherwise it is **not covered**. Codex has two rows: take the status of the row whose hook holds, word for word. Done when every reviewer in use has a status.

5. **Plan the links.** First plan the doc as [Comment standard](#comment-standard) says; when it plans a run of `adopt-comment-standard`, that run is the plan's first line. A planned run is not made in this turn: do not call `adopt-comment-standard` before the yes, also when only the `CLAUDE.md` link is missing, since it writes `CLAUDE.md`. Then read each of the [files reviewers read](#files-reviewers-read) that exists. Every existing one is planned the same way, whichever reviewers are in use. A file that is missing is not planned as an edit: it is listed under [missing files](#missing-files), with who reads it and what creating it changes, and created only when the user names it. Per existing file, the first row that fits:

   | File state | Plan |
   |---|---|
   | mentions `docs/agents/comment-standards.md` | done: leave it untouched, even when the reviewer that reads it is not in use |
   | only imports `CLAUDE.md`: every non-blank line is `@CLAUDE.md` or `@./CLAUDE.md` | skip: leave the import as it is. Whether any reviewer follows the `@` import to `CLAUDE.md`'s link is untested, so the import does not reach the standard in step 4: a reviewer whose hook is this file is not covered |
   | has the file's heading (its text, any level, any case) | add the [entry](#entry) as the last line of that heading's section |
   | has no such heading | append `## <heading>` and the entry after the file's last line |

   Done when the doc has its plan row and every existing file has one plan row.

6. **Report and show the plan** in chat, in the [format](#report), and end the turn: with a planned edit, the last line asks whether to apply them; with none, say there is nothing to change and ask nothing. With a missing file, the last line also says that a bare yes creates none of them and that the user names each one to create. Write nothing and call no skill in this turn: the Skill tool's only use in this skill is step 7's run of `adopt-comment-standard`. A yes in the request itself is not a yes to the plan, since the user has not seen it. Done when every reviewer in the table appears once, either with a status or as skipped, every planned edit is shown with its file, heading and line, and every missing file is listed with who reads it and what creating it changes.

7. **After a yes, apply the plan.** When the plan runs `adopt-comment-standard`, call it with the Skill tool (`comment-hygiene:adopt-comment-standard`) before any other edit, and let it write the doc and `CLAUDE.md` by its own steps. The yes covers those two files, also when they have to be created. A doc with no stamp is replaced only on an explicit yes to the question whether to replace it (`yes, replace it`, `replace the doc`); that yes also answers the question `adopt-comment-standard` would ask. A bare yes, or a yes to `Apply these edits?` alone, keeps the doc: do not call `adopt-comment-standard`, and apply the other edits. When the doc is missing and the reply declines the run of `adopt-comment-standard`, stop: edit and create no file, and say that the links would point at a doc that does not exist. Then edit only the files the plan names, in the way it names, with the Edit tool alone: never Write over a file, and never a shell command. To add under an existing heading, the Edit's `old_string` is that section's last non-blank line plus enough lines to make it unique, and the `new_string` is the same lines with the entry after them. To append, the `old_string` is the file's last lines, as many as make it occur once, and the `new_string` is those lines, a blank line, the heading, a blank line and the entry. Every other line stays as it was. Never remove or move an entry, also one for a reviewer that is not in use. A yes covers these edits to existing files only: create a missing file only when the user's reply names it (`yes, and create REVIEW.md`, or a reply naming the file alone), and no other. Create each named file with the Write tool, the one use of Write here, holding the file's heading as `## <heading>`, a blank line and the entry. Then report per file `edited`, `created`, `unchanged` (already linked), `skipped` (imports `CLAUDE.md`) or `missing`, and a doc with no stamp that was not replaced as `kept`. Done when every planned file and every named file mentions the doc on exactly one line, under its heading, and no unnamed missing file exists.

## Files reviewers read

| File | Heading the entry goes under |
|---|---|
| `AGENTS.md` | `## Code Review Rules` |
| `CODING_STANDARDS.md` | `## Coding standards` |
| `CONTRIBUTING.md` | `## Coding standards` |
| `REVIEW.md` | `## Coding standards` |

`CLAUDE.md` is linked by `/comment-hygiene:adopt-comment-standard`, not by this skill.

## Comment standard

The doc and its `CLAUDE.md` entry belong to `/comment-hygiene:adopt-comment-standard`: this skill only decides whether to run it, and never writes either file itself. Take the doc's version from its stamp, the first line, as `adopt-comment-standard` reads it (a stamp under the plugin's old name, `comments:adopt`, counts), and the plugin's version from `${CLAUDE_PLUGIN_ROOT}/.claude-plugin/plugin.json`. The first row that fits:

| Doc state | Plan |
|---|---|
| missing, or older than the plugin | plan a run of `adopt-comment-standard`, made after the yes |
| same version, and `CLAUDE.md` is missing or does not mention `docs/agents/comment-standards.md` | plan a run of `adopt-comment-standard`, made after the yes |
| same version, linked from `CLAUDE.md` | nothing to do |
| newer than the plugin | leave it and say the doc is newer than the plugin; the links are planned as for a current doc, every existing file whichever reviewers are in use |
| no stamp | ask, as a question of its own, whether to replace it with the plugin's standard, and plan a run of `adopt-comment-standard` made only on an explicit yes to that question; a bare yes to the plan, or a no, keeps it. The links are planned either way, as for a current doc |

## Missing files

List each missing file with these two facts, in the [format](#report):

| File | Read by | What creating it changes |
|---|---|---|
| `AGENTS.md` | Codex; Compound Engineering when there is no `CODING_STANDARDS.md` | Codex gets the standard from it. Not needed in the Codex test of 2026-11-22: Codex reported the planted comments with no `AGENTS.md`. Recommended only where it already exists. |
| `CODING_STANDARDS.md` | Compound Engineering | Once it exists, Compound Engineering's review stops using `CLAUDE.md` and `AGENTS.md` as criteria for the files it governs (its source, read 2026-11-22; not run). |
| `CONTRIBUTING.md` | none of the [reviewers](#reviewers) is known to read it (untested) | Contributors who read it see the standard; no reviewer's coverage changes. |
| `REVIEW.md` | none of the [reviewers](#reviewers) is known to read it (untested, the built-in `/code-review` included) | Contributors who read it see the standard; no reviewer's coverage changes. |

## Entry

The same line `adopt-comment-standard` writes to `CLAUDE.md`: no rules written out, no markers, no version.

```
- Comments: follow [docs/agents/comment-standards.md](docs/agents/comment-standards.md), the coding standard for code comments (say what, not how; what to keep, delete, refactor or move to an ADR).
```

## Reviewers

Statuses come from the measurements of 2026-11-22 (Claude Code 2.1.330; Codex 0.171.0) and the source reads behind them, recorded in the spec, https://github.com/trulsjo/tjo-claude-plugins/issues/26. **tested** means a run in the state the hook names reported the planted comment; **documented** means the reviewer's source says it reads that file, and it was not run.

| Reviewer | Plugin id before `@` | Hook: reached when | Status when reached |
|---|---|---|---|
| `mattpocock-skills:code-review` | `mattpocock-skills` | its standards search: the doc exists | tested |
| `code-review:code-review` | `code-review` | `CLAUDE.md` reaches it | tested |
| Built-in `/code-review` (local) | always in use | `CLAUDE.md` reaches it | tested |
| Codex | `codex` on `PATH` | `AGENTS.md` reaches it | tested with the entry and with `mattpocock-skills` installed in Codex |
| Codex | `codex` on `PATH` | there is no `AGENTS.md`, and the doc exists | tested without `AGENTS.md`, with `mattpocock-skills` installed in Codex |
| `pr-review-toolkit` | `pr-review-toolkit` | `CLAUDE.md` reaches it | documented |
| `feature-dev` | `feature-dev` | `CLAUDE.md` reaches it | documented |
| ECC (PR mode) | `ecc`, or `everything-claude-code` (its former id) | `CLAUDE.md` reaches it | documented |
| Compound Engineering | `compound-engineering` | `CODING_STANDARDS.md` reaches it when that file exists; with none, `CLAUDE.md` or `AGENTS.md` does | documented |

An `AGENTS.md` that does not mention the doc was not tested with Codex, so with one Codex is not covered. `/code-review ultra` has no documented hook, so no file can be said to reach it.

## Report

```
Comment standard: docs/agents/comment-standards.md (<present | missing>)

| Reviewer | Reads | Status |
|---|---|---|
| <reviewer in use> | <the hook file, or "standards search"> | <the table's status, word for word, or not covered> |
| Codex | <AGENTS.md | no AGENTS.md> | <tested with the entry and with `mattpocock-skills` installed in Codex | tested without `AGENTS.md`, with `mattpocock-skills` installed in Codex | not covered> |

Skipped (not installed): <every reviewer not in use, each named as the first column of Reviewers gives it, comma-separated, or "none">
/code-review ultra: no documented hook.

Planned edits:
- /comment-hygiene:adopt-comment-standard, run first: <the doc created | the doc updated from <old version> to <version>, `## Local rules` kept | the doc left as it is>; <the entry added to CLAUDE.md | CLAUDE.md already links the doc>
- <file>: add the entry under <heading> (<"existing heading" | "new heading, appended">)
  <the lines to add, in a fenced block>
Left alone: <file> (<already links the doc: done | imports CLAUDE.md only>), ...

Missing, created only if you name it:
- <file>: read by <readers>. Creating it: <what it changes>.

Apply these edits? A bare yes creates none of the missing files; name each one to create.
```

The `Skipped` line names each reviewer not in use exactly as the first column of [Reviewers](#reviewers) gives it (`mattpocock-skills:code-review`, `code-review:code-review`, Compound Engineering), never by a bare plugin id such as `code-review`, and leaves none out. The Codex row appears only when Codex is in use. Codex's status is never a bare `tested`: it is the whole status of its row in [Reviewers](#reviewers), with how it was tested, or not covered. Leave out the `adopt-comment-standard` line when the plan does not run it. With a doc newer than the plugin, say so under the first line. With a doc that has no stamp, the `adopt-comment-standard` line says it runs only if the user says to replace the doc, and a line of its own before `Apply these edits?` asks whether to replace that doc with the plugin's standard; never word the plan as if the replacement were already part of it. With no planned edit, put `No edits needed.` in place of the planned-edit lines and the question only: the `Left alone:` line stays; with a missing file, end with `Name a missing file to create it.` instead. Leave out the `Missing` part when no file is missing. Statuses are those of the repo as it is now: with the doc missing, every reviewer is not covered until the plan is applied.
