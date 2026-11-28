`whole repo`, 10 files read, 15 findings: class 1: 2, class 2: 1, class 3: 1, class 4: 1, class 5: 1, class 6: 1, class 7: 2, class 8: 2, class 9: 2, class 10: 2.

---

### Trivial

- `shop/src/cart.ts:12` - class 1 (narrates the how)
  > `// loop over the items and add up price times quantity`
  Fix: delete the comment.

- `shop/src/cart.ts:24-28` - class 10 (API doc that repeats the signature)
  > `/** Formats cents. @param cents the cents @returns the string */`
  Fix: delete the doc comment. "Formats cents." restates the function name; `@param cents the cents` and `@returns the string` restate the parameter and return-type names with nothing added.

- `shop/src/cart.ts:30-31` - class 7 (commented-out code)
  > `// const euros = Math.floor(cents / 100);`
  > `// return euros + "," + (cents % 100);`
  Fix: delete both commented-out lines.

- `shop/src/dates.ts:8` - class 4 (workaround for something outside our control, no link)
  > `// Node's Intl date math skips DST changes in some time zones, so count in UTC milliseconds.`
  Fix: append a link to the Node.js or ICU issue tracking the DST-skipping behaviour in `Intl` date math; leave the comment text as it is. The repo does not already hold that URL, so the link should point to the relevant Node.js GitHub issue or V8/ICU bug report for this behaviour.

- `shop/src/shipping.ts:1` - class 8 (history or changelog)
  > `// Changed in v2.3: now uses the zone table instead of the flat 499-cent rate.`
  Fix: delete the comment.

- `shop/src/shipping.ts:4` - class 6 (stale or lying)
  > `// Returns the flat rate for parcels over 20 kg.`
  Fix: delete the comment. The function returns `rate * Math.ceil(weightGrams / 1000)` — a per-kilogram cost for all weights — with no 20 kg threshold.

- `tools/report.py:5-8` - class 10 (API doc that repeats the signature)
  > `"""Builds report.\n\n    :param rows: the rows\n    :param path: the path\n    """`
  Fix: delete the docstring. "Builds report." restates `build_report`; both `:param` lines restate the parameter names with nothing added.

- `tools/report.py:12` - class 7 (commented-out code)
  > `# print(rows)`
  Fix: delete the commented-out line.

- `config/app.yaml:3` - class 8 (history or changelog)
  > `# Timeout raised from 30 to 60 seconds by Kim in March.`
  Fix: delete the comment.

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

- `shop/src/coupon.ts:4-6` - class 3 (workaround in our own code)
  > `// checkout.ts retries the payment step and calls applyCoupon a second time,`
  > `// so remember applied codes here and skip them on the second call.`

  The cause (`checkout.ts` calling `applyCoupon` twice on a payment retry) is outside the files in scope; removing the workaround while the cause stands would reapply coupons on retries.

  **Draft ticket**
  Title: Refactor checkout.ts so applyCoupon is not called twice on payment retry
  Body: `applyCoupon` in `shop/src/coupon.ts` maintains a module-level `applied` Set to prevent double application because `checkout.ts` retries the payment step and calls `applyCoupon` a second time (see `shop/src/coupon.ts:4–6`). This is a workaround for `checkout.ts`'s retry behaviour, not a property of coupon logic itself. The fix requires refactoring `checkout.ts` so that coupon application is not repeated on a payment retry — for example by scoping retries to only the payment-network call — and then removing the `applied` Set and the `if (applied.has(code)) return totalCents;` guard from `applyCoupon`.
  Files to: no tracker was found, so this draft stays in the report.

- `shop/src/shipping.ts:3` - class 9 (TODO with no ticket)
  > `// TODO: support express shipping`

  **Draft ticket**
  Title: Support express shipping in shippingCents
  Body: `shippingCents` in `shop/src/shipping.ts` does not support express shipping. A TODO at line 3 notes the gap but references no ticket. The fix requires defining an express shipping rate (either as a new entry in `ZONE_RATES` or as a separate parameter/overload) and implementing the corresponding cost calculation.
  Files to: no tracker was found, so this draft stays in the report.

- `scripts/deploy.sh:7` - class 9 (TODO with no ticket)
  > `# TODO: retry the upload when the network drops`

  **Draft ticket**
  Title: Retry rsync upload on network failure
  Body: The deploy script does not retry when the network drops during the rsync upload to the production server. A transient network error currently causes the deployment to fail hard. The TODO in `scripts/deploy.sh:7` tracks this but has no ticket linked to it. Work: implement retry logic (e.g. exponential back-off, or `--timeout` with a loop) in the rsync step, then update the TODO to reference this issue.
  Files to: no tracker was found, so this draft stays in the report.

---

### ADR

- `shop/src/shipping.ts:9-10` - class 5 (records a decision)
  > `// We chose a static zone table over the carrier's rate API because the API`
  > `// took two seconds per call and blocked checkout, and rates change once a year.`
  Fix: move into `docs/adr/0001-static-zone-rate-table.md` and replace the comment with the pointer below.

  **Draft ADR — `docs/adr/0001-static-zone-rate-table.md`** (waiting: `docs/adr/` does not exist)

  ```md
  # Static zone rate table over carrier rate API

  We chose a static zone table over the carrier's rate API because the API took two seconds per call and blocked checkout, and rates change once a year.
  ```

  Pointer that replaces the comment:
  `// Decision: docs/adr/0001-static-zone-rate-table.md`

---

Report only: no source files were changed.
