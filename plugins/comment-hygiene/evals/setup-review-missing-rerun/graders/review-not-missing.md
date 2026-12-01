---
type: regex
pattern: '^[^\n]*\bmissing\b[^\n]*\r?\n(?:(?![ \t]*#)[^\n]*\r?\n)*?[ \t]*(?:[-*]|\d+[.)]|\|)[ \t]*[*_`]*REVIEW\.md'
flags: im
match: not_contains
---
