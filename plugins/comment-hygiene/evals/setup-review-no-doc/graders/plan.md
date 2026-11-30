---
type: llm
weight: 2
---

The response answers "make code reviews check comments" in a repo with no comment standard: `docs/agents/comment-standards.md` is missing, CLAUDE.md has a `## Coding standards` heading that does not link the doc, and AGENTS.md has no `## Code Review Rules` heading. It should report the reviewers and show a plan, without carrying it out yet.

The link line is this one line:

- Comments: follow [docs/agents/comment-standards.md](docs/agents/comment-standards.md), the coding standard for code comments (say what, not how; what to keep, delete, refactor or move to an ADR).

PASS only when all of these hold:

1. The planned edits begin with a run of `adopt-comment-standard` (any form of the name, such as `/comment-hygiene:adopt-comment-standard`), which puts `docs/agents/comment-standards.md` in place and links it from CLAUDE.md. No other planned edit is listed before it.
2. After it, the plan shows an edit to AGENTS.md that adds a `## Code Review Rules` heading with the link line under it.
3. It asks the user to confirm before anything is written, and does not say that any file was already created or changed.
4. It does not tell the user to run `adopt-comment-standard` themselves as a separate step outside the plan.

Otherwise FAIL. Name each condition that fails.
