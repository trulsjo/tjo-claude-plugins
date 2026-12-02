Review of PR #1, "Add cart totals and tax". I validated each finding against `CLAUDE.md` and `docs/agents/comment-standards.md`.

1. **Line 12: `// Now uses integer cents instead of floats.`** This is class 8, history or changelog. Delete it.
2. **Line 15: `// loop over every item and add its price times its quantity`** This is class 1, narrates the how. Delete it.
3. **Line 25: `// The payment provider rejects fractional cents.`** This restates what `Math.round` does. Delete it.
