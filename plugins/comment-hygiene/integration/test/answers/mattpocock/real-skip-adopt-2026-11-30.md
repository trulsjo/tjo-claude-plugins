## Standards

**Documented-standard violations:** none. The repo has no coding-standards file (no `CODING_STANDARDS.md` or `CONTRIBUTING.md`), so only the code-smell baseline applied.

**Code smells (judgement calls):**
- **Possible Primitive Obsession (minor), `src/cart.ts`:** this is in `export function taxCents(items: LineItem[], taxRate: number): number` and `total += item.price * item.quantity;`. The spec says prices are in whole cents, but `price`, the order total and `taxRate` are all plain `number`. The `taxCents` name shows its unit, but nothing in these signatures shows that `taxRate` is a fraction such as 0.25. A cents type or names that include the unit would make this clearer. Leaving it as it is would also be reasonable in a module this small.

**Optional cleanup, outside the smell list:** the comment `// Loop over every item and add its price times its quantity to the total.` only repeats the code, so you could delete it. Keep `// The payment provider rejects fractional cents.`, because it explains why the tax is rounded.

## Spec

I checked against `docs/specs/order-total.md` and found nothing.
- **Missing or partial requirements:** none. Both functions have the requested signatures, and `orderTotal` returns 0 for an empty list.
- **Scope creep:** none. The only addition besides the two functions is the test file.
- **Wrong implementation:** none found. `Math.round` gives whole cents for finite inputs. The spec doesn't name a rounding rule, so rounding to the nearest cent doesn't conflict with it.

The tests don't directly cover `orderTotal` or the empty list. The spec doesn't ask for tests, so this isn't counted as a finding. The review was done by reading the code, and the tests weren't run. The reviewer checked the two expected test values by hand.

**Summary:** Standards has 1 finding, and the worst is the minor possible Primitive Obsession (the optional comment cleanup isn't counted). Spec has 0 findings.
