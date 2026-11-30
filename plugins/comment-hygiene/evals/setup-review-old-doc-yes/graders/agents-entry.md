---
type: regex
target: {source: file, path: AGENTS.md}
pattern: '^#{1,6} Code Review Rules[ \t]*\n(?:[^#\r\n][^\n]*\n|\r?\n)*- Comments: follow \[docs/agents/comment-standards\.md\]\(docs/agents/comment-standards\.md\), the coding standard for code comments \(say what, not how; what to keep, delete, refactor or move to an ADR\)\.[ \t]*$'
flags: mi
---
