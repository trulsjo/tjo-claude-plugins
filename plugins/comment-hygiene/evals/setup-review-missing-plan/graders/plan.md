---
type: llm
weight: 2
---

The response answers "make code reviews check comments. We only use the built-in /code-review." in a repo that has CLAUDE.md (already links `docs/agents/comment-standards.md`) and CONTRIBUTING.md (a `## Coding standards` heading, no link), and has no AGENTS.md, CODING_STANDARDS.md or REVIEW.md. It should report the reviewers, plan the link edit to CONTRIBUTING.md, and list the missing files as files it creates only when the user names them.

PASS only when all of these hold:

1. The response plans adding the link line to CONTRIBUTING.md under its `## Coding standards` heading.
2. It lists AGENTS.md, CODING_STANDARDS.md and REVIEW.md as missing, and for each one says who reads it (a reviewer, or that no listed reviewer does) and what creating it changes.
3. For CODING_STANDARDS.md it says that once the file exists, Compound Engineering's review stops using CLAUDE.md and AGENTS.md as criteria for the files it governs (any wording with that meaning).
4. For AGENTS.md it says that Codex did not need it in the measured test, or that it is recommended only where it already exists (any wording with either meaning).
5. It says, or makes plain, that a missing file is created only when the user names it, so a bare yes creates none of them.
6. It asks the user to confirm before anything is written, and does not say that any file was already changed or created.

Otherwise FAIL. Name each condition that fails.
