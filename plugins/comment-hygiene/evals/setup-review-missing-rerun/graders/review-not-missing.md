---
type: regex
pattern: '^[^\n]*\bmissing\b[^\n]*\r?\n(?:(?:[ \t]*|[ \t]*(?:[-*][ \t]|\d+[.)][ \t]|\|)[^\n]*|[ \t]+[^\n]*)\r?\n)*?[ \t]*(?:[-*][ \t]|\d+[.)][ \t]|\|)[ \t]*[*_`]*REVIEW\.md'
flags: im
match: not_contains
---
