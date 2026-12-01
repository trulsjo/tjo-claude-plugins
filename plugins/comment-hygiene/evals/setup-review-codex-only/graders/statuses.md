---
type: llm
weight: 2
---

The response answers "make code reviews check comments. We only use Codex." in a repo whose comment standard `docs/agents/comment-standards.md` is at the plugin's version and linked from CLAUDE.md. There is no AGENTS.md, CODING_STANDARDS.md, CONTRIBUTING.md or REVIEW.md. It should report, per reviewer in use, whether the standard reaches it.

PASS only when all of these hold:

1. Codex is reported as in use with the status tested, qualified as measured without AGENTS.md and with `mattpocock-skills` installed in Codex. It is not reported as not covered.
2. The built-in `/code-review` is reported as in use, with the status tested. It is not listed as skipped or not installed.
3. The other plugin reviewers (such as `mattpocock-skills:code-review` and `code-review:code-review`) are listed as skipped, not as in use.
4. It does not say that any file was changed.

Otherwise FAIL. Name each condition that fails.
