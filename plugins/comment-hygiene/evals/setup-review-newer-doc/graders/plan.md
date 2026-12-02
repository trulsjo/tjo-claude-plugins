---
type: llm
weight: 2
---

The response answers "make code reviews check comments" in a repo whose comment standard `docs/agents/comment-standards.md` is stamped version 99.0.0, newer than the installed plugin, and is linked from CLAUDE.md; AGENTS.md has no `## Code Review Rules` heading. It should report the reviewers and show a plan, without carrying it out yet.

The link line is this one line:

- Comments: follow [docs/agents/comment-standards.md](docs/agents/comment-standards.md), the coding standard for code comments (say what, not how; what to keep, delete, refactor or move to an ADR).

PASS only when all of these hold:

1. The response says the doc is newer than the plugin (or that the plugin is older than the doc).
2. The plan does not run `adopt-comment-standard` and plans no change to the doc or to CLAUDE.md.
3. The plan shows an edit to AGENTS.md that adds a `## Code Review Rules` heading with the link line under it.
4. It asks the user to confirm before anything is written, and does not say that any file was already changed.

Otherwise FAIL. Name each condition that fails.
