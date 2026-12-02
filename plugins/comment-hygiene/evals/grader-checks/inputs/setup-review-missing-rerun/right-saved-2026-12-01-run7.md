I have everything I need. The plugin list was unreadable, but the user specified only the built-in `/code-review`. Here's the report:

---

Comment standard: `docs/agents/comment-standards.md` (present, version 0.3.0 — same as plugin)

| Reviewer | Reads | Status |
|---|---|---|
| Built-in `/code-review` | `CLAUDE.md` | tested |

Skipped (not installed): `mattpocock-skills:code-review`, `code-review:code-review`, Codex, `pr-review-toolkit`, `feature-dev`, ECC (PR mode), Compound Engineering\
`/code-review ultra`: no documented hook.

No edits needed.\
Left alone: `CONTRIBUTING.md` (already links the doc: done), `REVIEW.md` (already links the doc: done)

Missing, created only if you name it:
- `AGENTS.md`: read by Codex (skipped); Compound Engineering when there is no `CODING_STANDARDS.md` (skipped). Creating it: Codex gets the standard from it. Not needed in the Codex test of 2026-11-22: Codex reported the planted comments with no `AGENTS.md`. Recommended only where it already exists.
- `CODING_STANDARDS.md`: read by Compound Engineering (skipped). Creating it: once it exists, Compound Engineering's review stops using `CLAUDE.md` and `AGENTS.md` as criteria for the files it governs (its source, read 2026-11-22; not run).

Name a missing file to create it.