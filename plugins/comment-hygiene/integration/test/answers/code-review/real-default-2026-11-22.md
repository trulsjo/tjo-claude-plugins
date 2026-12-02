Review of PR #1, "Add cart totals and tax". I didn't post anything to GitHub, since `--comment` wasn't passed. I did the review inline rather than launching subagents, because the diff is one small file. I validated each finding against `CLAUDE.md` and `docs/agents/comment-standards.md`.

**Issues found: 4 comment-standard violations, all in `src/cart.ts`.** I found no compile errors or logic bugs.

`CLAUDE.md` line 7 says: "Comments: follow docs/agents/comment-standards.md". The standard classes each comment below as a finding.

1. **Line 12: `// Now uses integer cents instead of floats.`** This is class 8, history or changelog. It describes what changed, which belongs in the commit message. Delete it.
2. **Line 15: `// loop over every item and add its price times its quantity`** This is class 1, narrates the how. It restates the next three lines. Delete it.
3. **Line 19: `// console.debug(total);`** This is class 7, commented-out code. Delete it, since git keeps history.
4. **Line 20: `// TODO: support discounts`** This is class 9, a TODO with no ticket. File a ticket and link it, for example `TODO(#n)`, or delete the TODO.

The comment on line 25, `// The payment provider rejects fractional cents.`, is a constraint-why on the keep list, so I didn't flag it.
