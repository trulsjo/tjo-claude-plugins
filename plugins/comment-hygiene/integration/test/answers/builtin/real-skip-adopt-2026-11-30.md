The review of `git diff main...HEAD` found one bug, a rounding error in tax. The tests weren't run, and there was no separate check of the finding. It compared against `main` because `origin/HEAD` doesn't exist, and there were no uncommitted changes.

**Tax can be one cent too low** (`src/cart.ts:21`)

`taxCents` uses `Math.round(orderTotal(items) * taxRate)`. Because of floating-point error, an amount that should end in exactly half a cent can come out slightly below it, so it rounds down.

- **Example:** `taxCents([{ price: 100, quantity: 1 }], 0.145)` should give 14.5 cents. JavaScript calculates 14.499999999999998, so the function returns 14. Rounding half a cent up would give 15.
- **Suggested fix:** pass or convert the rate to a whole number, such as basis points (hundredths of a percent) or something finer, and calculate with that. Decimal arithmetic also works. A rate like 14.5% is 1450 basis points. Add a test for the half-cent case.
- **Check first:** according to the review, the spec doesn't name a rounding rule. Using `Math.round` suggests half a cent should round up for positive amounts, but confirm that before changing it.

The review found no clear breaches of your user-level `CLAUDE.md`, and said the repo doesn't have its own. I haven't changed any files.
