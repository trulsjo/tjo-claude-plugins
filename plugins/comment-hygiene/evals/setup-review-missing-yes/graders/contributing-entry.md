---
type: regex
target: {source: file, path: CONTRIBUTING.md}
pattern: '^#{1,6} Coding standards[ \t]*\n(?:[^#\r\n][^\n]*\n|\r?\n)*- Comments: follow \[docs/agents/comment-standards\.md\]\(docs/agents/comment-standards\.md\), the coding standard for code comments \(say what, not how; what to keep, delete, refactor or move to an ADR\)\.[ \t]*$'
flags: mi
---
