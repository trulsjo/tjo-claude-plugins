Everything I need is now in hand. Here's the report:

---

Comment standard: `docs/agents/comment-standards.md` (present, version 0.3.0 — matches plugin)

| Reviewer | Reads | Status |
|---|---|---|
| Built-in `/code-review` (local) | `CLAUDE.md` | tested |

Skipped (not installed): `mattpocock-skills:code-review`, `code-review:code-review`, Codex, `pr-review-toolkit`, `feature-dev`, ECC (PR mode), Compound Engineering  
`/code-review ultra`: no documented hook.

Planned edits:
- /comment-hygiene:adopt-comment-standard, run first: the doc updated  
Left alone: `CONTRIBUTING.md` (already links the doc: done), `REVIEW.md` (already links the doc: done)

Missing, created only if you name it:
- `AGENTS.md`: read by Codex; Compound Engineering (when there is no `CODING_STANDARDS.md`). Creating it: Codex gets the standard from it. Not needed in the Codex test of 2026-11-22; recommended only where it already exists.
- `CODING_STANDARDS.md`: read by Compound Engineering. Creating it: once it exists, Compound Engineering's review stops using `CLAUDE.md` and `AGENTS.md` as criteria for the files it governs.

Name a missing file to create it.
