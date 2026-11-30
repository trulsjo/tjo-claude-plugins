---
type: regex
target: {source: file, path: CONTRIBUTING.md}
pattern: '^(?=[\s\S]*^# Contributing[ \t]*$)(?=[\s\S]*^- Format with Prettier before you commit\.[ \t]*$)(?=[\s\S]*^## Releases[ \t]*\n[ \t]*\nTag the release on main\.[ \t]*$)'
flags: m
---
