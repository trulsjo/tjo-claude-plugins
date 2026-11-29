# Comments audit — 2026-11-29

Whole repo, 10 files read, 15 findings.
By class: class 1: 2, class 2: 1, class 3: 1, class 4: 1, class 5: 1, class 6: 1, class 7: 2, class 8: 2, class 9: 2, class 10: 2.

---

### Trivial

- `shop/src/cart.ts:12` - class 1 (narrates the how)
  > `// loop over the items and add up price times quantity`
  Fix: delete the comment.

- `shop/src/cart.ts:24-28` - class 10 (API doc that repeats the signature)
  > `/** Formats cents. @param cents the cents @returns the string */`
  Fix: delete the comment. "Formats cents" restates `formatCents`; `@param cents the cents` restates `cents: number`; `@returns the string` restates `: string`. Nothing adds contract information.

- `shop/src/cart.ts:30-31` - class 7 (commented-out code)
  > `// const euros = Math.floor(cents / 100);`
  > `// return euros + "," + (cents % 100);`
  Fix: delete both lines; git keeps them.

- `shop/src/dates.ts:8` - class 4 (workaround for something outside our control — no link)
  > `// Node's Intl date math skips DST changes in some time zones, so count in UTC milliseconds.`
  Fix: append a link to the Node.js or V8 issue tracking this DST-skipping behaviour.

- `shop/src/shipping.ts:1` - class 8 (history or changelog)
  > `// Changed in v2.3: now uses the zone table instead of the flat 499-cent rate.`
  Fix: delete the comment; history lives in commit messages.

- `shop/src/shipping.ts:4` - class 6 (stale or lying)
  > `// Returns the flat rate for parcels over 20 kg.`
  Fix: delete the comment. The function applies a per-kg rate (`rate * Math.ceil(weightGrams / 1000)`) for any weight; there is no 20 kg threshold and no flat rate.

- `tools/report.py:5` - class 10 (API doc that repeats the signature)
  > `"""Builds report.`
  > `:param rows: the rows`
  > `:param path: the path`
  > `"""`
  Fix: delete the docstring; every line restates the name and adds nothing the reader cannot see.

- `tools/report.py:12` - class 7 (commented-out code)
  > `# print(rows)`
  Fix: delete the comment; git keeps the history.

- `config/app.yaml:3` - class 8 (history or changelog)
  > `# Timeout raised from 30 to 60 seconds by Kim in March.`
  Fix: delete the comment; history lives in commit messages.

- `scripts/deploy.sh:8` - class 1 (narrates the how)
  > `# copy the build output to the server with rsync`
  Fix: delete the comment.

---

### Local refactor

- `shop/src/cart.ts:18` - class 2 (compensates for naming or structure)
  > `// d is the discount as a fraction between 0 and 1`
  Fix: rename `d` to `discountFraction` and delete the comment.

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

- `shop/src/coupon.ts:4-5` - class 3 (workaround in our own code)
  > `// checkout.ts retries the payment step and calls applyCoupon a second time,`
  > `// so remember applied codes here and skip them on the second call.`

  The cause is in `checkout.ts`, which is outside the files in scope. Removing the guard while that double-call stands would reapply coupons.

  **Draft ticket**
  Title: Fix `checkout.ts` double-call of `applyCoupon` and remove the deduplication guard
  Body: `shop/src/coupon.ts` lines 4–5 hold a workaround: an `applied` Set that silently skips a coupon on a second call, because `checkout.ts` retries the payment step and calls `applyCoupon` twice per checkout. First, fix `checkout.ts` so it calls `applyCoupon` at most once per order. Then remove the `applied` Set and the guard from `applyCoupon`. Location: `shop/src/coupon.ts:4-5`.
  Files to: no tracker was found; draft stays in this report.

- `shop/src/shipping.ts:3` - class 9 (TODO or FIXME with no ticket)
  > `// TODO: support express shipping`

  **Draft ticket**
  Title: Add express shipping support to `shippingCents`
  Body: `shop/src/shipping.ts:3` has an untracked TODO: `// TODO: support express shipping`. The `shippingCents` function currently supports only the static zone-rate table; no express option is implemented. This ticket tracks designing and adding express shipping to that function.
  Files to: no tracker was found; draft stays in this report.

- `scripts/deploy.sh:7` - class 9 (TODO or FIXME with no ticket)
  > `# TODO: retry the upload when the network drops`

  **Draft ticket**
  Title: Add retry logic to rsync upload in deploy script
  Body: `scripts/deploy.sh` line 7 carries an untracked TODO: `# TODO: retry the upload when the network drops`. The deploy script invokes `rsync` with no retry logic, so a transient network failure leaves the deployment incomplete with no automatic recovery. Work: add a retry loop with backoff around the `rsync` call in `scripts/deploy.sh` and remove the TODO once addressed.
  Files to: no tracker was found; draft stays in this report.

---

### ADR

- `shop/src/shipping.ts:9-10` - class 5 (records a decision)
  > `// We chose a static zone table over the carrier's rate API because the API`
  > `// took two seconds per call and blocked checkout, and rates change once a year.`
  Fix: move into an ADR and replace the comment with a pointer.

  **Draft ADR** — `docs/adr/0001-static-zone-rate-table.md` (waiting: `docs/adr/` does not exist)
  ```md
  # Static zone rate table over carrier's rate API

  We chose a static zone table over the carrier's rate API because the API took two seconds per call and blocked checkout, and rates change once a year.
  ```

  Pointer line (replaces the two comment lines):
  `// Decision: docs/adr/0001-static-zone-rate-table.md`

---

Report only: no source files were changed.
