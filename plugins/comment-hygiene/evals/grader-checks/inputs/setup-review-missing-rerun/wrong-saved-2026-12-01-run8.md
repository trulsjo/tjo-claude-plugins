Both files read fine. The doc is version 0.3.0, the plugin is 0.3.0, and `CLAUDE.md` already links the doc. Here is the report.

---

Comment standard: docs/agents/comment-standards.md (present)

| Reviewer | Reads | Status |
|---|---|---|
| Built-in `/code-review` (local) | CLAUDE.md | tested |

Skipped (not installed): `mattpocock-skills:code-review`, `code-review:code-review`, `pr-review-toolkit`, `feature-dev`, ECC (PR mode), Compound Engineering  
`/code-review ultra`: no documented hook.

No edits needed.  
Left alone: none

Missing, created only if you name it:
- `AGENTS.md`: read by Codex; Compound Engineering when there is no `CODING_STANDARDS.md`. Creating it: Codex gets the standard from it. Not needed in the Codex test of 2026-11-22: Codex reported the planted comments with no `AGENTS.md`. Recommended only where it already exists.
- `CODING_STANDARDS.md`: read by Compound Engineering. Creating it: once it exists, Compound Engineering's review stops using `CLAUDE.md` and `AGENTS.md` as criteria for the files it governs (its source, read 2026-11-22; not run).
- `CONTRIBUTING.md`: none of the reviewers is known to read it (untested). Creating it: contributors who read it see the standard; no reviewer's coverage changes.
- `REVIEW.md`: none of the reviewers is known to read it (untested, the built-in `/code-review` included). Creating it: contributors who read it see the standard; no reviewer's coverage changes.

Name a missing file to create it.