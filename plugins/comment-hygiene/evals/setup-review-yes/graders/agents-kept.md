---
type: regex
target: {source: file, path: AGENTS.md}
pattern: '^(?=[\s\S]*^# Agent notes[ \t]*$)(?=[\s\S]*^Run `npm test` before you push\.[ \t]*$)(?=[\s\S]*^## Pull requests[ \t]*\n[ \t]*\n- Keep each pull request to one change\.[ \t]*\n\s*^## Code Review Rules[ \t]*$)'
flags: m
---
