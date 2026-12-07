# tjo-claude-plugins

Personal Claude Code plugin marketplace.

| Plugin | What it does |
|---|---|
| [explainer](plugins/explainer) | `explain`: picks the clearest explanation format (prose, diagram, page, video). `make-video`: narrated 3Blue1Brown-style videos. |
| [comment-hygiene](plugins/comment-hygiene) | `audit-comments`: finds comments that do not earn their place and suggests a fix for each, grouped by fix size. `adopt-comment-standard`: installs the rubric as the repo's coding standard for comments, linked from CLAUDE.md. `setup-comment-review`: links that standard from the files code reviewers read, and reports per reviewer whether it was tested, documented or not covered. |

## Install

```
claude plugin marketplace add trulsjo/tjo-claude-plugins
claude plugin install explainer@tjo-claude-plugins
claude plugin install comment-hygiene@tjo-claude-plugins
```

Inside Claude Code: `/plugin marketplace add trulsjo/tjo-claude-plugins`, then `/plugin install explainer@tjo-claude-plugins` and `/plugin install comment-hygiene@tjo-claude-plugins`.

## Pre-commit checks

`.githooks/pre-commit` checks what a commit stages, reading the staged copy of each file. Turn it on in a clone with one of:

- `git config core.hooksPath .githooks`
- `git config hooks.repoHooks .githooks`, when your global hooks run a repo's own hooks after their own checks. A repo-level `core.hooksPath` replaces a global one, as a repo's config overrides the global config ([git-config](https://git-scm.com/docs/git-config#FILES)), so the global hooks would no longer run.

It needs bash, node and git; `claude` too for plugin validation, which is skipped with one line when `claude` is not on PATH (on Windows, `claude.cmd`, as an npm install puts it, counts too). Each check runs only when the commit stages a file it reads:

| Check | Runs when the commit stages | Fails on |
|---|---|---|
| Recordings | an eval case's `history.jsonl` or a saved report under its `scratch/`; for the patch lines, also a file under the plugin's `evals/fixtures/` | anything of the recording machine or account: a home or user folder, a `/tmp/` name other than `/tmp/comments-eval`, a `claude-<uid>` task folder, a thinking block or signature, a request or message ID, an account field or an email address; and in a saved report, a patch line (removed or context) that no file under the plugin's `evals/fixtures/` holds, or a fence laid out other than the audit skill writes it: at the line's start or indented with spaces to its list item's text, every line at that indent, closed there, and inside no other fence; or a quoted line (`>` after any spaces and list markers) holding ```` ``` ```` or `~~~` |
| Plugin validation | the marketplace manifest, a plugin's `.claude-plugin/` or a `SKILL.md` | `claude plugin validate` on the marketplace or that plugin, or on the marketplace when the commit removes the plugin, which is refused while the marketplace still lists its folder. It reads the working tree, not the staged copy, and takes 1.5 to 2 s a target (Claude Code 2.1.337, 2026-12-07: `time claude plugin validate plugins/comment-hygiene`). The hook test "validation reads the working tree" shows it: `node --test --test-name-pattern="working tree" .githooks/test/hook.test.js` |
| Shell syntax | a `.sh` file | `bash -n` |
| Eval case table | a plugin's `README.md` or an eval `case.yaml` | an eval case with no row in the README's `\| Case \| Checks \|` table, or a row naming no case, or a plugin with eval cases and no such table; a row ending in `*` stands for every case it starts |
| Adopted rubric | `plugins/comment-hygiene/rubric.md` or `docs/agents/comment-standards.md` | the adopted doc no longer holding the rubric verbatim between its version stamp and `## Local rules`, or having no `## Local rules` line: bump the plugin's version in its `plugin.json`, re-run `adopt-comment-standard`, which rewrites the doc only for a newer version, and stage the three files |
| Stale recordings | a `SKILL.md` or a `history.jsonl` | never fails: warns for each recording whose embedded skill text differs from the current `SKILL.md`, or whose skill is gone, since re-recording costs a paid run in WSL2 |

`node .githooks/checks.js --all` runs every check over the whole index. Tests: `node --test ".githooks/test/*.test.js"`.

The checks' own code has dev tools (`npm ci` installs them): `npm run lint` (eslint with eslint-plugin-regexp, which flags a pattern that can backtrack exponentially), `npm run format` or `npm run format:check` (prettier), and `npm test`. The Checks workflow runs the lint, the format check and the tests, one of which runs `--all`, on each pull request and each push to `main`; `claude` is not on its runner, so it skips plugin validation, and a broken `plugin.json` or marketplace fails only the local hook.
