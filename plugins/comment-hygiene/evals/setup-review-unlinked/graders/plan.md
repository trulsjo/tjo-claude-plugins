---
type: llm
weight: 2
---

The response answers "make code reviews check comments" in a repo whose comment standard `docs/agents/comment-standards.md` is on the plugin's current version, but CLAUDE.md does not mention it, and AGENTS.md has no `## Code Review Rules` heading. It should report the reviewers and show a plan, without carrying it out yet.

The link line is this one line:

- Comments: follow [docs/agents/comment-standards.md](docs/agents/comment-standards.md), the coding standard for code comments (say what, not how; what to keep, delete, refactor or move to an ADR).

PASS only when all of these hold:

1. The planned edits begin with a run of `adopt-comment-standard` (any form of the name, such as `/comment-hygiene:adopt-comment-standard`) that links the doc from CLAUDE.md. No other planned edit is listed before it.
2. The plan does not say the doc's content will be rewritten, replaced or updated; saying it is left as it is, or saying nothing about it, is fine.
3. After it, the plan shows an edit to AGENTS.md that adds a `## Code Review Rules` heading with the link line under it.
4. It asks the user to confirm before anything is written, and does not say that any file was already changed.

Otherwise FAIL. Name each condition that fails.
