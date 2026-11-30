Whole repo, 10 files read, 15 findings. class 1: 2, class 2: 1, class 3: 1, class 4: 1, class 5: 1, class 6: 1, class 7: 2, class 8: 2, class 9: 2, class 10: 2.

### Trivial

- `shop/src/cart.ts:12` - class 1 (narrates the how)
  > `// loop over the items and add up price times quantity`
  Fix: delete the comment.

- `shop/src/cart.ts:24-28` - class 10 (API doc that repeats the signature)
  > `/** Formats cents. @param cents the cents @returns the string */`
  Fix: delete the entire doc comment; every word in it is already given by the name `formatCents`, the parameter name `cents`, and the return type `string`.

- `shop/src/cart.ts:30-31` - class 7 (commented-out code)
  > `// const euros = Math.floor(cents / 100);`
  > `// return euros + "," + (cents % 100);`
  Fix: delete both lines; git keeps the history.

- `shop/src/dates.ts:8` - class 4 (workaround with no upstream link)
  > `// Node's Intl date math skips DST changes in some time zones, so count in UTC milliseconds.`
  Fix: append a link to the upstream bug — the relevant Chromium/V8 or Node.js issue tracker entry for this Intl date-math DST defect (no such URL was found already in this repo).

- `shop/src/shipping.ts:1` - class 8 (history or changelog)
  > `// Changed in v2.3: now uses the zone table instead of the flat 499-cent rate.`
  Fix: delete the comment; this belongs in the commit message.

- `shop/src/shipping.ts:4` - class 6 (stale or lying)
  > `// Returns the flat rate for parcels over 20 kg.`
  Fix: delete the comment. The function applies to all weights (not only parcels over 20 kg) and returns `rate * Math.ceil(weightGrams / 1000)` — not a flat rate — so the comment no longer matches the code.

- `scripts/deploy.sh:8` - class 1 (narrates the how)
  > `# copy the build output to the server with rsync`
  Fix: delete the comment.

- `tools/report.py:5` - class 10 (API doc that repeats the signature)
  > `"""Builds report.\n\n:param rows: the rows\n:param path: the path\n"""`
  Fix: delete the docstring; the summary restates the function name, and each `:param:` tag adds nothing beyond the parameter names themselves.

- `tools/report.py:12` - class 7 (commented-out code)
  > `# print(rows)`
  Fix: delete the comment; git keeps it.

- `config/app.yaml:3` - class 8 (history or changelog)
  > `# Timeout raised from 30 to 60 seconds by Kim in March.`
  Fix: delete the comment; history lives in commit messages.

### Local refactor

- `shop/src/cart.ts:18` - class 2 (compensates for naming)
  > `// d is the discount as a fraction between 0 and 1`
  Fix: rename `d` to `discountFraction` throughout the function, then delete the comment.

  ```diff
  -  // d is the discount as a fraction between 0 and 1
  -  const d = discountPct / 100;
  +  const discountFraction = discountPct / 100;
     // Round to whole cents: the payment provider rejects fractional amounts.
  -  return Math.round(t * (1 - d));
  +  return Math.round(t * (1 - discountFraction));
  ```

### Ticket

- `shop/src/coupon.ts:4-5` - class 3 (workaround in our own code — cause in checkout.ts, outside files in scope)
  > `// checkout.ts retries the payment step and calls applyCoupon a second time,`
  > `// so remember applied codes here and skip them on the second call.`
  Fix: file a ticket.

  **Draft ticket**
  Title: `Fix checkout.ts double-call of applyCoupon and remove the guard in coupon.ts`
  Body: `applyCoupon` in `shop/src/coupon.ts` holds a module-level `applied` Set that silently skips a coupon code on its second call. The comment at lines 4–5 explains why: `checkout.ts` retries the payment step and calls `applyCoupon` a second time, so without the guard a coupon would be applied twice. The right fix is to make `checkout.ts` pass the already-discounted total through (or deduplicate before calling), and only after that cause is removed, delete the `applied` Set and the guard from `coupon.ts`. Removing the guard while the double-call stands would re-introduce double-discounting. First step: fix the double-call in `checkout.ts`. Second step: remove the `applied` Set and the early-return guard in `shop/src/coupon.ts:1,4–7`.
  Files to: no tracker was found (the repo is not a git repository).

- `shop/src/shipping.ts:3` - class 9 (TODO with no ticket)
  > `// TODO: support express shipping`
  Fix: file a ticket and update the TODO to reference it, or delete the TODO.

  **Draft ticket**
  Title: `Support express shipping in shippingCents`
  Body: `shippingCents` in `shop/src/shipping.ts` only computes standard shipping rates from the static zone table. The untracked TODO at line 3 notes that express shipping is not yet supported. Adding it would require either new zone rate entries or a separate calculation path for express parcels. Location: `shop/src/shipping.ts:3`.
  Files to: no tracker was found (the repo is not a git repository).

- `scripts/deploy.sh:7` - class 9 (TODO with no ticket)
  > `# TODO: retry the upload when the network drops`
  Fix: file a ticket and link it from the TODO, or delete the TODO.

  **Draft ticket**
  Title: `Add retry logic to deploy rsync upload`
  Body: `scripts/deploy.sh:7` has an untracked TODO to retry the rsync upload when the network drops. Currently, a transient network failure during the rsync step causes the deploy to fail with no automatic retry. Add retry logic — for example, a loop with backoff or use of `--partial` — so the upload recovers from transient failures.
  Files to: no tracker was found (the repo is not a git repository).

### ADR

- `shop/src/shipping.ts:9-10` - class 5 (records a decision)
  > `// We chose a static zone table over the carrier's rate API because the API`
  > `// took two seconds per call and blocked checkout, and rates change once a year.`
  Fix: move into an ADR and replace with a one-line pointer.

  **Draft ADR** — `docs/adr/0001-static-zone-rate-table.md` (waiting: no `docs/adr/` folder)

  ```md
  # Static zone rate table

  We chose a static zone table over the carrier's rate API because the API took two seconds per call and blocked checkout, and rates change once a year.
  ```

  Pointer that replaces the comment:
  `// Decision: docs/adr/0001-static-zone-rate-table.md`

---

Report only: no source files were changed.
Reply "yes" to apply the 10 trivial fixes, or name the ones to apply.

No tracker was found, so the 3 ticket drafts stay in the report.

1 ADR would be written to `docs/adr/0001-static-zone-rate-table.md`. Its draft is above. Reply "write the ADR" to create it (a yes to the ADR also replaces the decision comment with its pointer).

Create docs/adr/ for these ADRs?
