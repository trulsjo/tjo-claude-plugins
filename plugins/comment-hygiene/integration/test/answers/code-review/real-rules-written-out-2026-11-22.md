## Code review: PR #1 "Add cart totals and tax"

I found 4 violations of the comment rules in [CLAUDE.md](CLAUDE.md), all in `src/cart.ts`. I found no bugs. The arithmetic is correct, and the `Math.round` call is justified by the constraint-why comment, which stays.

1. **`src/cart.ts:12`** has the comment `// Now uses integer cents instead of floats.` It records history, which breaks the rule "Comments must not record history ("now uses X instead of Y", "added by")." Delete it.
2. **`src/cart.ts:14`** has the comment `// loop over every item and add its price times its quantity`. It narrates what the next lines plainly do, which breaks "Comments must not narrate what the next lines plainly do." Delete it.
3. **`src/cart.ts:18`** has `// console.debug(total);`. This is commented-out code, which breaks "Commented-out code must not be committed." Delete it.
4. **`src/cart.ts:19`** has `// TODO: support discounts`. It names no ticket, which breaks "Every TODO or FIXME must name a ticket." File a ticket and reference it, for example `TODO(#n)`, or delete the TODO.

I did not post anything to GitHub because `--comment` was not passed.
