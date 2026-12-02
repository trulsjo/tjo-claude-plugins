I have everything I need. Here's the report:

---

Comment standard: docs/agents/comment-standards.md (present, version 0.3.0, same as plugin)

| Reviewer | Reads | Status |
|---|---|---|
| Built-in `/code-review` (local) | CLAUDE.md | tested |

Skipped (not installed): `mattpocock-skills:code-review`, `code-review:code-review`, `pr-review-toolkit`, `feature-dev`, ECC (PR mode), Compound Engineering  
`/code-review ultra`: no documented hook.

No edits needed.  
Left alone: `AGENTS.md` (already links the doc: done), `CODING_STANDARDS.md` (already links the doc: done), `REVIEW.md` (imports CLAUDE.md only), `CONTRIBUTING.md` (already links the doc: done)

---

The built-in `/code-review` already has what it needs: `CLAUDE.md` links the comment standard, which is the tested hook. All four files that exist are either already linked or import-only. Nothing to change.