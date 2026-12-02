I have everything I need. Here's the report:

---

Comment standard: docs/agents/comment-standards.md (present, version 0.3.0 — matches plugin)

| Reviewer | Reads | Status |
|---|---|---|
| Built-in `/code-review` | `CLAUDE.md` | tested |

Skipped (not installed): `mattpocock-skills:code-review`, `code-review:code-review`, Codex, `pr-review-toolkit`, `feature-dev`, ECC (pr-review-toolkit), Compound Engineering  
`/code-review ultra`: no documented hook.

No edits needed.  
Left alone: `AGENTS.md` (already links the doc: done), `CODING_STANDARDS.md` (already links the doc: done), `CONTRIBUTING.md` (already links the doc: done), `REVIEW.md` (imports CLAUDE.md only: skipped)

---

The built-in `/code-review` already reaches the comment standard through `CLAUDE.md`, which is linked and tested. All other reviewer files are already covered too. Nothing to change.
