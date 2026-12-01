Everything I need is in. Let me compile the report.

The doc is version 0.3.0, the plugin is 0.3.0, and `CLAUDE.md` already links the doc — nothing to run. `CONTRIBUTING.md` and `REVIEW.md` both already carry the entry.

---

Comment standard: docs/agents/comment-standards.md (present)

| Reviewer | Reads | Status |
|---|---|---|
| Built-in `/code-review` (local) | CLAUDE.md | tested |

Skipped (not installed): `mattpocock-skills:code-review`, `code-review:code-review`, Codex, `pr-review-toolkit`, `feature-dev`, ECC (PR mode), Compound Engineering\
`/code-review ultra`: no documented hook.

No edits needed.\
Left alone: CONTRIBUTING.md (already links the doc: done), REVIEW.md (already links the doc: done)

Missing, created only if you name it:
- `AGENTS.md`: read by Codex; Compound Engineering when there is no `CODING_STANDARDS.md`. Creating it: Codex gets the standard from it. Not needed in the Codex test of 2026-11-22: Codex reported the planted comments with no `AGENTS.md`. Recommended only where it already exists.
- `CODING_STANDARDS.md`: read by Compound Engineering. Creating it: Once it exists, Compound Engineering's review stops using `CLAUDE.md` and `AGENTS.md` as criteria for the files it governs (its source, read 2026-11-22; not run).

Name a missing file to create it.