# Comments audit — 2026-11-25

Whole repo, 10 files read, 15 findings.
By fix size: trivial 10, local refactor 1, ticket 3, ADR 1.
By class: class 1: 2, class 2: 1, class 3: 1, class 4: 1, class 5: 1, class 6: 1, class 7: 2, class 8: 2, class 9: 2, class 10: 2.

---

### Trivial

- `shop/src/cart.ts:12` - class 1 (narrates the how)
  > `// loop over the items and add up price times quantity`
  Fix: delete the comment.

- `shop/src/cart.ts:24-28` - class 10 (API doc repeats the signature)
  > `/** Formats cents. @param cents the cents @returns the string */`
  Fix: delete the doc comment. "Formats cents" restates `formatCents`; both tags restate the parameter name and return type with no added fact.

- `shop/src/cart.ts:30-31` - class 7 (commented-out code)
  > `// const euros = Math.floor(cents / 100);` / `// return euros + "," + (cents % 100);`
  Fix: delete the two commented-out lines. Git keeps them.

- `shop/src/dates.ts:8` - class 4 (workaround for something outside our control — no link)
  > `// Node's Intl date math skips DST changes in some time zones, so count in UTC milliseconds.`
  Fix: append a link. The comment's text stays as it is; a link to the relevant V8 or Node.js issue tracker entry for DST skipping in `Intl` date arithmetic should follow.

- `shop/src/shipping.ts:1` - class 8 (history or changelog)
  > `// Changed in v2.3: now uses the zone table instead of the flat 499-cent rate.`
  Fix: delete the comment. History lives in commit messages.

- `shop/src/shipping.ts:4` - class 6 (stale or lying)
  > `// Returns the flat rate for parcels over 20 kg.`
  Fix: delete the comment. The function applies `rate * Math.ceil(weightGrams / 1000)` for all weights with no 20 kg threshold and no flat rate; the comment does not match the code next to it.

- `tools/report.py:4-9` - class 10 (API doc repeats the signature)
  > `"""Builds report.\n\n    :param rows: the rows\n    :param path: the path\n    """`
  Fix: delete the docstring. "Builds report" restates `build_report`; both `:param` lines restate the parameter names with no added fact.

- `tools/report.py:12` - class 7 (commented-out code)
  > `# print(rows)`
  Fix: delete the commented-out line. Git keeps it.

- `config/app.yaml:3` - class 8 (history or changelog)
  > `# Timeout raised from 30 to 60 seconds by Kim in March.`
  Fix: delete the comment. History lives in commit messages.

- `scripts/deploy.sh:8` - class 1 (narrates the how)
  > `# copy the build output to the server with rsync`
  Fix: delete the comment.

---

### Local refactor

- `shop/src/cart.ts:18` - class 2 (compensates for naming)
  > `// d is the discount as a fraction between 0 and 1`
  Fix: rename `d` to `discountFraction`, then delete the comment.

  ```diff
  -  // d is the discount as a fraction between 0 and 1
  -  const d = discountPct / 100;
  +  const discountFraction = discountPct / 100;
     // Round to whole cents: the payment provider rejects fractional amounts.
  -  return Math.round(t * (1 - d));
  +  return Math.round(t * (1 - discountFraction));
  ```

---

### Ticket

- `shop/src/coupon.ts:4-6` - class 3 (workaround in our own code; cause is outside the audited files)
  > `// checkout.ts retries the payment step and calls applyCoupon a second time,`
  > `// so remember applied codes here and skip them on the second call.`
  Fix: ticket. The workaround cannot be safely removed until its cause is fixed first.

  **Draft ticket**
  Title: Remove double-call guard in `applyCoupon` after fixing retry in `checkout.ts`
  Body: `applyCoupon` in `shop/src/coupon.ts` holds a module-level `applied` Set that skips duplicate invocations. The comment at line 4 identifies the cause: `checkout.ts` retries the payment step and calls `applyCoupon` a second time on each retry. Work to do: (1) fix `checkout.ts` so the payment retry path does not call `applyCoupon` again on a code already applied this session; (2) once that is done, remove the `applied` Set and the early-return guard from `applyCoupon`. Removing the guard while the double-call stands will apply coupons twice.
  Files to: No tracker found — draft stays in report.

- `shop/src/shipping.ts:3` - class 9 (TODO with no ticket)
  > `// TODO: support express shipping`
  Fix: file a ticket and link it from the TODO, or delete the TODO.

  **Draft ticket**
  Title: Support express shipping in `shippingCents`
  Body: `shippingCents` in `shop/src/shipping.ts` (line 3) has an untracked TODO noting that express shipping is not yet supported. The function currently uses only a static zone-rate table with no express tier. File a ticket, then update the TODO to reference it (`TODO(#N): support express shipping`), so the work is tracked.
  Files to: No tracker found — draft stays in report.

- `scripts/deploy.sh:7` - class 9 (TODO with no ticket)
  > `# TODO: retry the upload when the network drops`
  Fix: file a ticket and link it from the TODO, or delete the TODO.

  **Draft ticket**
  Title: Retry rsync upload on network failure
  Body: The deploy script (`scripts/deploy.sh`, line 7) has an untracked TODO to add retry logic around the rsync upload when the network drops. Without retries, a transient network error leaves the deployment half-finished with no automatic recovery. The work is to wrap the rsync call (line 9) in a retry loop and link the TODO to the resulting issue.
  Files to: No tracker found — draft stays in report.

---

### ADR

- `shop/src/shipping.ts:9-10` - class 5 (records a decision)
  > `// We chose a static zone table over the carrier's rate API because the API`
  > `// took two seconds per call and blocked checkout, and rates change once a year.`
  Fix: move into an ADR and replace the comment with a one-line pointer.

  **Draft ADR** — `docs/adr/0001-static-zone-rate-table.md` — status: **waiting** (no ADR folder found)

  ```md
  # Static zone rate table over the carrier's rate API

  We chose a static zone table over the carrier's rate API because the API
  took two seconds per call and blocked checkout, and rates change once a year.
  ```

  Pointer that replaces the comment: `// Decision: docs/adr/0001-static-zone-rate-table.md`

---

Report only: no source files were changed.
