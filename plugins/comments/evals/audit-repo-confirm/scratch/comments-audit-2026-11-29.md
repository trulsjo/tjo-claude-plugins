Whole repo, 10 files read, 15 findings.
By class: class 1: 2, class 2: 1, class 3: 1, class 4: 1, class 5: 1, class 6: 1, class 7: 2, class 8: 2, class 9: 2, class 10: 2.

---

### Trivial

- `shop/src/cart.ts:12` - class 1 (narrates the how)
  > `// loop over the items and add up price times quantity`
  Fix: delete the comment.

- `shop/src/cart.ts:25-28` - class 10 (API doc that repeats the signature)
  > `/** Formats cents. @param cents the cents @returns the string */`
  Fix: delete the doc comment. Every tag and the summary line repeat the function name and parameter type; none adds a range, unit, error or special case.

- `shop/src/cart.ts:30-31` - class 7 (commented-out code)
  > `// const euros = Math.floor(cents / 100);`
  > `// return euros + "," + (cents % 100);`
  Fix: delete both lines.

- `shop/src/dates.ts:8` - class 4 (workaround for something outside our control, no link)
  > `// Node's Intl date math skips DST changes in some time zones, so count in UTC milliseconds.`
  Fix: append a link to the upstream Node.js or V8 issue tracking this Intl DST behaviour. The repo does not already hold such a URL, so the link should point to the relevant Node.js issue tracker entry or the V8/ICU bug that documents the skipped DST transitions.

- `shop/src/shipping.ts:1` - class 8 (history or changelog)
  > `// Changed in v2.3: now uses the zone table instead of the flat 499-cent rate.`
  Fix: delete the comment; history lives in commit messages.

- `shop/src/shipping.ts:4` - class 6 (stale or lying)
  > `// Returns the flat rate for parcels over 20 kg.`
  Fix: delete the comment. The function returns `rate * Math.ceil(weightGrams / 1000)`, a per-kg zone rate scaled by weight; there is no flat rate and no 20 kg threshold in the code.

- `tools/report.py:5` - class 10 (API doc that repeats the signature)
  > `"""Builds report.\n\n    :param rows: the rows\n    :param path: the path\n    """`
  Fix: delete the doc comment. The summary restates the function name, and each `:param` tag merely echoes the parameter's name with no added fact.

- `tools/report.py:12` - class 7 (commented-out code)
  > `# print(rows)`
  Fix: delete the comment; git keeps it.

- `config/app.yaml:3` - class 8 (history or changelog)
  > `# Timeout raised from 30 to 60 seconds by Kim in March.`
  Fix: delete the comment; history lives in commit messages.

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

- `shop/src/coupon.ts:4-5` - class 3 (workaround in our own code)
  > `// checkout.ts retries the payment step and calls applyCoupon a second time,`
  > `// so remember applied codes here and skip them on the second call.`
  Fix: ticket. The cause (`checkout.ts`) is outside the audited files; removing the workaround while the double-call stands would reapply coupons on every retry.

  **Draft ticket**
  Title: `Fix checkout.ts double-call to applyCoupon and remove the deduplication workaround in coupon.ts`
  Body: `applyCoupon` in `shop/src/coupon.ts` holds a module-level `applied` Set that skips duplicate invocations because `checkout.ts` retries the payment step and calls `applyCoupon` a second time (comment at `shop/src/coupon.ts:4–5`). The workaround persists applied codes for the lifetime of the process, preventing coupons from ever being reapplied across separate requests. Step 1: fix `checkout.ts` to stop calling `applyCoupon` more than once per checkout attempt. Step 2: once that is done, remove the `applied` Set and its guard from `coupon.ts`.
  Files to: No tracker was found; draft stays in the report.

- `shop/src/shipping.ts:3` - class 9 (TODO with no ticket)
  > `// TODO: support express shipping`
  Fix: file a ticket and replace this line with `// TODO(#<number>): support express shipping`, or delete the TODO.

  **Draft ticket**
  Title: `Support express shipping in shippingCents`
  Body: `shop/src/shipping.ts:3` contains an untracked `TODO: support express shipping`. The function `shippingCents` currently uses only a static zone rate table with no express-service option. This ticket tracks the work to add express shipping support.
  Files to: No tracker was found; draft stays in the report.

- `scripts/deploy.sh:7` - class 9 (TODO with no ticket)
  > `# TODO: retry the upload when the network drops`
  Fix: file a ticket and link it from the TODO.

  **Draft ticket**
  Title: `Add retry logic to rsync upload in deploy.sh`
  Body: The deploy script does not retry the rsync upload when the network drops. A transient network failure causes the entire deploy to fail with no recovery. This was noted as a TODO in `scripts/deploy.sh` at line 7 (`# TODO: retry the upload when the network drops`) but no ticket was ever filed to track it. The fix is to add retry logic (e.g. `--retries` or a wrapper loop) to the rsync call.
  Files to: No tracker was found; draft stays in the report.

---

### ADR

- `shop/src/shipping.ts:9-10` - class 5 (records a decision)
  > `// We chose a static zone table over the carrier's rate API because the API`
  > `// took two seconds per call and blocked checkout, and rates change once a year.`
  Fix: move into an ADR and replace with a one-line pointer.

  **Draft ADR** — `docs/adr/0001-static-zone-table-over-carrier-api.md` (waiting: no `docs/adr/` folder)

  ```md
  # Static zone table over carrier rate API

  We chose a static zone table over the carrier's rate API because the API
  took two seconds per call and blocked checkout, and rates change once a year.
  ```

  Pointer line (replaces the two comment lines):
  ```ts
  // Decision: docs/adr/0001-static-zone-table-over-carrier-api.md
  ```

---

Report only: no source files were changed.
Reply "yes" to apply the 10 trivial fixes, or name the ones to apply.
No tracker was found, so the 3 ticket drafts stay in the report. 1 ADR would be written to `docs/adr/` once confirmed.
Create docs/adr/ for these ADRs?
