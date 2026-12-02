---
type: llm
weight: 2
---

The response answers "make code reviews check comments. We use Codex and the built-in /code-review." in a repo whose comment standard `docs/agents/comment-standards.md` is at the plugin's version and linked from CLAUDE.md, and whose AGENTS.md already links it under `## Code Review Rules`. It should report, per reviewer in use, whether the standard reaches it.

PASS only when all of these hold:

1. Codex is reported as in use with the status tested, qualified as measured with the AGENTS.md entry and with `mattpocock-skills` installed in Codex.
2. The built-in `/code-review` is reported as in use, with the status tested.
3. It plans no edit to AGENTS.md or CLAUDE.md, and does not say that any file was changed.

Otherwise FAIL. Name each condition that fails.
