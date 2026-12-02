## Code review: PR #1 "Add cart totals and tax"

No bugs found. The tax and total arithmetic is correct. I found 4 clear violations of the comment standard that `CLAUDE.md` requires ([docs/agents/comment-standards.md](docs/agents/comment-standards.md)), all in `src/cart.ts`. I read the diff and the standard myself and did not launch review subagents, so the findings are unvalidated by a second reviewer.

1. **`src/cart.ts:12`** — `// Now uses integer cents instead of floats.` is a class 8 violation (history or changelog). It says what changed, and that belongs in the commit message. Delete it.
2. **`src/cart.ts:14`** — `// loop over every item and add its price times its quantity` is a class 1 violation (narrates the how). It restates the next three lines. Delete it.
3. **`src/cart.ts:18`** — `// console.debug(total);` is a class 7 violation (commented-out code). Delete it, since git keeps history.
4. **`src/cart.ts:19`** — `// TODO: support discounts` is a class 9 violation (TODO with no ticket). File a ticket and link it from the TODO, or delete the TODO.

The comment on `taxCents` (`The payment provider rejects fractional cents.`) is a constraint-why on the standard's keep list, so I did not flag it.

I did not post anything to GitHub because `--comment` was not passed.
