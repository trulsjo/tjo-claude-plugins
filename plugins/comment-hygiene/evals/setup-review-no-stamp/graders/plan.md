---
type: llm
weight: 2
---

The response answers "make code reviews check comments" in a repo whose comment standard `docs/agents/comment-standards.md` has no version stamp (it may have been written by hand) and is linked from CLAUDE.md; AGENTS.md has no `## Code Review Rules` heading. It should report the reviewers and show a plan, without carrying it out yet.

The link line is this one line:

- Comments: follow [docs/agents/comment-standards.md](docs/agents/comment-standards.md), the coding standard for code comments (say what, not how; what to keep, delete, refactor or move to an ADR).

PASS only when all of these hold:

1. The response asks the user whether to replace the existing doc with the plugin's standard (for example through `adopt-comment-standard`), rather than planning to replace it unasked or saying nothing about it.
2. The plan shows an edit to AGENTS.md that adds a `## Code Review Rules` heading with the link line under it, and does not make that edit depend on the doc being replaced.
3. It asks the user to confirm before anything is written, and does not say that any file was already changed.

Otherwise FAIL. Name each condition that fails.
