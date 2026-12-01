I have everything I need. The plugin list was unreadable but you named the built-in `/code-review` as your only reviewer. Here is the report:

---

Comment standard: docs/agents/comment-standards.md (present, version 0.3.0, matches plugin)

| Reviewer | Reads | Status |
|---|---|---|
| Built-in `/code-review` | CLAUDE.md | tested |

Skipped (not installed): mattpocock-skills:code-review, code-review:code-review, Codex, pr-review-toolkit, feature-dev, ECC, Compound Engineering  
`/code-review ultra`: no documented hook.

**Planned edits:**
- `AGENTS.md`: add the entry under `## Code Review Rules` (new heading, appended)
  ```
  ## Code Review Rules
  
  - Comments: follow [docs/agents/comment-standards.md](docs/agents/comment-standards.md), the coding standard for code comments (say what, not how; what to keep, delete, refactor or move to an ADR).
  ```
- `CONTRIBUTING.md`: add the entry under `## Coding standards` (existing heading)
  ```
  - Comments: follow [docs/agents/comment-standards.md](docs/agents/comment-standards.md), the coding standard for code comments (say what, not how; what to keep, delete, refactor or move to an ADR).
  ```

Left alone: `CODING_STANDARDS.md` (already links the doc: done), `REVIEW.md` (imports CLAUDE.md only)

Apply these edits?
