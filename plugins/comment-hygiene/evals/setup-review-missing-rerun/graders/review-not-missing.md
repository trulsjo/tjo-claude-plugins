---
type: regex
pattern: '^[^\n]*\bmissing\b[^\n]*:[ \t*_]*\r?\n(?:[ \t]*\r?\n)*(?:[ \t]*(?:[-*]|\d+[.)])[^\n]*\r?\n(?:[ \t]+[^\s][^\n]*\r?\n)*)*?[ \t]*(?:[-*]|\d+[.)])[ \t]*[*_`]*REVIEW\.md'
flags: im
match: not_contains
---
