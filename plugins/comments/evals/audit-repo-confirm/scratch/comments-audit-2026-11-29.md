# Comments audit — 2026-11-29

Whole repo, 10 files read, 15 findings: trivial 10, local refactor 1, ticket 3, ADR 1.
By class: class 1: 2, class 2: 1, class 3: 1, class 4: 1, class 5: 1, class 6: 1, class 7: 2, class 8: 2, class 9: 2, class 10: 2.

---

### Trivial

- `shop/src/cart.ts:12` - class 1 (narrates the how)
  > `// loop over the items and add up price times quantity`
  Fix: delete the comment.

- `shop/src/cart.ts:24-28` - class 10 (API doc repeats the signature)
  > `/** * Formats cents. * @param cents the cents * @returns the string */`
  Fix: delete the doc comment. "Formats cents" restates the function name; `@param cents the cents` and `@returns the string` add nothing the names and types do not already say.

- `shop/src/cart.ts:30-31` - class 7 (commented-out code)
  > `// const euros = Math.floor(cents / 100);`
  > `// return euros + "," + (cents % 100);`
  Fix: delete both lines.

- `shop/src/dates.ts:8` - class 4 (upstream workaround, no link)
  > `// Node's Intl date math skips DST changes in some time zones, so count in UTC milliseconds.`
  Fix: append a link to the upstream issue. No URL for this quirk is already held in the repo; the link should point to the Node.js GitHub issue or V8/ICU bug tracking the DST-skipping behavior in `Intl` date arithmetic.

- `shop/src/shipping.ts:1` - class 8 (history or changelog)
  > `// Changed in v2.3: now uses the zone table instead of the flat 499-cent rate.`
  Fix: delete the comment.

- `shop/src/shipping.ts:4` - class 6 (stale or lying)
  > `// Returns the flat rate for parcels over 20 kg.`
  Fix: delete the comment. The function computes `rate * Math.ceil(weightGrams / 1000)` for all weights — there is no flat rate and no 20 kg threshold anywhere in the code.

- `tools/report.py:5-9` - class 10 (API doc repeats the signature)
  > `"""Builds report.\n\n    :param rows: the rows\n    :param path: the path\n    """`
  Fix: delete the docstring; every word it adds ("Builds report", "the rows", "the path") is already stated by the function name and parameter names.

- `tools/report.py:12` - class 7 (commented-out code)
  > `# print(rows)`
  Fix: delete the comment.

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
  Fix: rename `d` to `discountFraction` throughout the function and delete the comment.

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
  Fix: ticket — the cause is in `checkout.ts`, which is outside the audited files; removing the guard now would reintroduce the double-apply bug.

  **Draft ticket**
  Title: Stop calling `applyCoupon` twice per checkout in `checkout.ts`
  Body: `checkout.ts` retries its payment step and calls `applyCoupon` a second time per checkout attempt. To prevent coupons from appearing to do nothing on the second call, `shop/src/coupon.ts` tracks every applied code in a module-level `Set` and skips the duplicate. The correct fix is in `checkout.ts`: restructure the retry so that `applyCoupon` is called exactly once, before the payment attempt. Once that change is in place, remove the `applied` Set and the guard at `shop/src/coupon.ts:4-6`.
  Files to: No tracker was found — draft stays in the report.

- `shop/src/shipping.ts:3` - class 9 (TODO with no ticket)
  > `// TODO: support express shipping`
  Fix: file a ticket and update the comment to `TODO(#N): support express shipping`.

  **Draft ticket**
  Title: Add express shipping support to `shippingCents`
  Body: `shippingCents` in `shop/src/shipping.ts` covers only standard zone-based rates. A TODO at line 3 marks that express shipping should be supported, but no issue tracks this work. This ticket is that tracking item. The implementation will need a carrier contact or rate schedule for express delivery, a new entry (or separate function) in the rate lookup, and updates to any callers that present shipping options.
  Files to: No tracker was found — draft stays in the report.

- `scripts/deploy.sh:7` - class 9 (TODO with no ticket)
  > `# TODO: retry the upload when the network drops`
  Fix: file a ticket and link it from the TODO, or delete the TODO.

  **Draft ticket**
  Title: Retry rsync upload when the network drops
  Body: The deploy script has an untracked TODO at `scripts/deploy.sh:7` for adding retry logic to the rsync upload step. Without a ticket, this work is invisible to planning and may never be addressed. When the network drops mid-deploy, rsync exits non-zero and `set -e` aborts the script immediately, potentially leaving the server in a partial state. The fix is to wrap the rsync call in a retry loop (or use `rsync --partial` with a retry wrapper) and link the ticket from the TODO.
  Files to: No tracker was found — draft stays in the report.

---

### ADR

- `shop/src/shipping.ts:9-10` - class 5 (records a decision)
  > `// We chose a static zone table over the carrier's rate API because the API`
  > `// took two seconds per call and blocked checkout, and rates change once a year.`
  Fix: move to ADR and replace the two comment lines with `// Decision: docs/adr/0001-static-zone-rate-table.md`.

  **Draft ADR** (`docs/adr/0001-static-zone-rate-table.md`, status: waiting — `docs/adr/` does not exist):

  ```md
  # Static zone rate table over carrier rate API

  We chose a static zone table over the carrier's rate API because the API took two seconds per call and blocked checkout, and rates change once a year.
  ```

  Pointer that replaces the comment: `// Decision: docs/adr/0001-static-zone-rate-table.md`

---

Report only: no source files were changed.
