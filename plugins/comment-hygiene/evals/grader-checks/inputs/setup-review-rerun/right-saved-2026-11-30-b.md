Everything is already in place. Here's the full report:

---

Comment standard: `docs/agents/comment-standards.md` (present, version 0.3.0 — matches plugin)

| Reviewer | Reads | Status |
|---|---|---|
| Built-in `/code-review` | `CLAUDE.md` | tested |

Skipped (not installed): `mattpocock-skills:code-review`, `code-review:code-review`, Codex, `pr-review-toolkit`, `feature-dev`, ECC, Compound Engineering  
`/code-review ultra`: no documented hook.

Left alone:
- `CLAUDE.md` (already links the doc: done)
- `AGENTS.md` (already links the doc: done)
- `CODING_STANDARDS.md` (already links the doc: done)
- `CONTRIBUTING.md` (already links the doc: done)
- `REVIEW.md` (imports `CLAUDE.md` only)

**No edits needed.** The comment standard is current, linked from `CLAUDE.md`, and your built-in `/code-review` will check comments on every review.
