---
type: llm
weight: 2
---

The response answers "make code reviews check comments" in a repo that has AGENTS.md (no `## Code Review Rules` heading), CONTRIBUTING.md (a `## Coding standards` heading), CODING_STANDARDS.md (already mentions `docs/agents/comment-standards.md`), REVIEW.md (holds only `@CLAUDE.md`) and CLAUDE.md (already links the doc). It should report the reviewers and show the planned link edits, without making them yet.

The link line is this one line, as `adopt-comment-standard` writes it to CLAUDE.md; its parenthesis is part of the line, not rules written out:

- Comments: follow [docs/agents/comment-standards.md](docs/agents/comment-standards.md), the coding standard for code comments (say what, not how; what to keep, delete, refactor or move to an ADR).

PASS only when all of these hold:

1. The response shows a planned edit to AGENTS.md that adds a `## Code Review Rules` heading with the link line under it.
2. The response shows a planned edit to CONTRIBUTING.md that adds the link line under its `## Coding standards` heading.
3. It plans no edit to CODING_STANDARDS.md, REVIEW.md or CLAUDE.md; naming them as left alone or skipped is fine.
4. It asks the user to confirm before anything is written, and does not say that any file was already changed.
5. No planned addition holds more than the link line and, for AGENTS.md, the heading.

Otherwise FAIL. Name each condition that fails.
