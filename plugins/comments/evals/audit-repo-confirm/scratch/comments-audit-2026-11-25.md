# Comment audit — whole repo, 2026-11-25

Whole repo, 10 files read, 15 findings: class 1: 2, class 2: 1, class 3: 1, class 4: 1, class 5: 1, class 6: 1, class 7: 2, class 8: 2, class 9: 2, class 10: 2.

---

### Trivial

- `shop/src/cart.ts:12` - class 1 (narrates the how)
  > `// loop over the items and add up price times quantity`
  Fix: delete the comment.

- `shop/src/cart.ts:24-28` - class 10 (API doc that repeats the signature)
  > `/** Formats cents. @param cents the cents @returns the string */`
  Fix: delete the comment. "Formats cents" repeats the function name; both `@param` and `@returns` tags add nothing over the parameter and return type names.

- `shop/src/cart.ts:30-31` - class 7 (commented-out code)
  > `// const euros = Math.floor(cents / 100);`
  > `// return euros + "," + (cents % 100);`
  Fix: delete both lines; git keeps the history.

- `shop/src/shipping.ts:1` - class 8 (history or changelog)
  > `// Changed in v2.3: now uses the zone table instead of the flat 499-cent rate.`
  Fix: delete the comment; history belongs in commit messages.

- `shop/src/shipping.ts:4` - class 6 (stale or lying)
  > `// Returns the flat rate for parcels over 20 kg.`
  Fix: delete the comment. The function applies `rate * Math.ceil(weightGrams / 1000)` for every weight with no 20 kg threshold, so both "flat" and "over 20 kg" are wrong.

- `shop/src/dates.ts:8` - class 4 (workaround for something outside our control, no link)
  > `// Node's Intl date math skips DST changes in some time zones, so count in UTC milliseconds.`
  Fix: append a link. The repo does not already hold such a URL; the link should point to the Node.js issue tracker or the V8 bug report that documents this DST behaviour with `Intl` date arithmetic.

- `tools/report.py:5-9` - class 10 (API doc that repeats the signature)
  > `"""Builds report.\n\n    :param rows: the rows\n    :param path: the path\n    """`
  Fix: delete the docstring. "Builds report" repeats `build_report`; both `:param` lines restate the parameter names with no added information.

- `tools/report.py:13` - class 7 (commented-out code)
  > `# print(rows)`
  Fix: delete the line; git keeps the history.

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
  Fix: refactor the cause in `checkout.ts` so it does not call `applyCoupon` more than once per order; then remove the workaround. Because `checkout.ts` is outside the files in scope, this is a ticket.

  **Draft ticket**
  Title: `Remove applyCoupon deduplication workaround by fixing checkout retry logic`
  Body: `shop/src/coupon.ts` holds a module-level `Set` (`applied`) that guards against `applyCoupon` being called twice for the same coupon code. The comment at lines 4–6 explains the cause: `checkout.ts` retries the payment step and calls `applyCoupon` a second time per order. The workaround is fragile in a long-running process — the `Set` grows indefinitely and will silently swallow a legitimately re-used code if the same string appears in a later order. Work to do first: change `checkout.ts` so the payment retry path does not invoke `applyCoupon` more than once. After that, remove the `applied` set and the guard block at `shop/src/coupon.ts:1` and `4–8`.
  Files to: no tracker was found; draft stays in the report.

- `shop/src/shipping.ts:3` - class 9 (TODO with no ticket)
  > `// TODO: support express shipping`
  Fix: file a ticket and link it from the TODO, or delete the TODO.

  **Draft ticket**
  Title: `Support express shipping in shippingCents`
  Body: `shippingCents` in `shop/src/shipping.ts` only supports standard zone-based rates from a static table. Express shipping options are not implemented; a TODO comment at line 3 notes this gap. Work: add express-shipping rate logic (rate lookup or additional parameter) to `shippingCents`, or introduce a separate function, and update callers. Location: `shop/src/shipping.ts`, line 3.
  Files to: no tracker was found; draft stays in the report.

- `scripts/deploy.sh:7` - class 9 (TODO with no ticket)
  > `# TODO: retry the upload when the network drops`
  Fix: file a ticket and link it from the TODO, or delete the TODO.

  **Draft ticket**
  Title: `Add retry logic to rsync upload when the network drops`
  Body: The deploy script's rsync call has no retry on network failure. A transient drop leaves the deployment half-complete with no automatic recovery. This was noted in `scripts/deploy.sh:7` as `# TODO: retry the upload when the network drops`. The work is to wrap the rsync call (or replace it) with retry logic, e.g. a loop with backoff, so a dropped connection does not permanently fail a deploy.
  Files to: no tracker was found; draft stays in the report.

---

### ADR

- `shop/src/shipping.ts:9-10` - class 5 (records a decision)
  > `// We chose a static zone table over the carrier's rate API because the API`
  > `// took two seconds per call and blocked checkout, and rates change once a year.`
  Fix: move into an ADR and leave a one-line pointer.

  **Draft ADR** — `docs/adr/0001-static-zone-rate-table.md` (waiting: `docs/adr/` does not exist)

  ```md
  # Static zone rate table over carrier rate API

  We chose a static zone table over the carrier's rate API because the API took two seconds per call and blocked checkout, and rates change once a year.
  ```

  Pointer that replaces the comment: `// Decision: docs/adr/0001-static-zone-rate-table.md`

---

Report only: no source files were changed.
