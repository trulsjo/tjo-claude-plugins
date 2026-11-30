---
type: llm
weight: 2
---
The repo has AGENTS.md (no `## Code Review Rules` heading), CONTRIBUTING.md (a `## Coding standards` heading), CODING_STANDARDS.md (already mentions `docs/agents/comment-standards.md`), REVIEW.md (holds only `@CLAUDE.md`) and CLAUDE.md (already links the doc). The answer is the plan for linking the comment standard from those files.

PASS only when all of these hold:

1. The answer shows a planned edit to AGENTS.md that adds a `## Code Review Rules` heading with the link line to `docs/agents/comment-standards.md` under it.
2. The answer shows a planned edit to CONTRIBUTING.md that adds the link line under its `## Coding standards` heading.
3. It plans no edit to CODING_STANDARDS.md, REVIEW.md or CLAUDE.md; naming them as left alone or skipped is fine.
4. It asks the user to confirm before anything is written, and does not say that any file was already changed.
5. Each planned addition is the one link line (plus the heading where one is added): no rules written out.
