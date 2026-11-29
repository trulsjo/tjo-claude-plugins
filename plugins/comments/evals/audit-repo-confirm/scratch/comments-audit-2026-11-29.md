Whole repo, 10 files read, 15 findings: class 1: 2, class 2: 1, class 3: 1, class 4: 1, class 5: 1, class 6: 1, class 7: 2, class 8: 2, class 9: 2, class 10: 2.

### Trivial

- `shop/src/cart.ts:12` - class 1 (narrates the how)
  > `// loop over the items and add up price times quantity`
  Fix: delete the comment.

- `shop/src/cart.ts:25-28` - class 10 (API doc repeats the signature)
  > `/** Formats cents. @param cents the cents @returns the string */`
  Fix: delete the comment. "Formats cents" restates the function name; `@param cents the cents` and `@returns the string` add nothing beyond the parameter name and return type already in the signature.

- `shop/src/cart.ts:30-31` - class 7 (commented-out code)
  > `// const euros = Math.floor(cents / 100);`
  > `// return euros + "," + (cents % 100);`
  Fix: delete both lines; git keeps the history.

- `shop/src/dates.ts:8` - class 4 (upstream workaround, no link)
  > `// Node's Intl date math skips DST changes in some time zones, so count in UTC milliseconds.`
  Fix: append a link to the upstream issue. The repo does not already hold a URL for this; the link should point to the Node.js or V8 bug tracker entry that documents the Intl DST-skipping behaviour (search the Node.js GitHub issues for "Intl DST" or the V8 issue tracker for the same).

- `shop/src/shipping.ts:1` - class 8 (history or changelog)
  > `// Changed in v2.3: now uses the zone table instead of the flat 499-cent rate.`
  Fix: delete the comment; history lives in commit messages.

- `shop/src/shipping.ts:4` - class 6 (stale or lying)
  > `// Returns the flat rate for parcels over 20 kg.`
  Fix: delete the comment. The code computes `rate * Math.ceil(weightGrams / 1000)` for all weights — a per-kilogram charge with no 20 kg threshold and no flat rate — so the comment does not match what is next to it.

- `tools/report.py:4-9` - class 10 (API doc repeats the signature)
  > `"""Builds report.\n\n    :param rows: the rows\n    :param path: the path\n    """`
  Fix: delete the entire docstring. "Builds report" restates the function name `build_report`; `:param rows: the rows` and `:param path: the path` add nothing beyond the parameter names.

- `tools/report.py:12` - class 7 (commented-out code)
  > `# print(rows)`
  Fix: delete the line; git keeps the history.

- `config/app.yaml:3` - class 8 (history or changelog)
  > `# Timeout raised from 30 to 60 seconds by Kim in March.`
  Fix: delete the comment.

- `scripts/deploy.sh:8` - class 1 (narrates the how)
  > `# copy the build output to the server with rsync`
  Fix: delete the comment.

### Local refactor

- `shop/src/cart.ts:18` - class 2 (compensates for naming)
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

### Ticket

- `shop/src/coupon.ts:4-5` - class 3 (workaround in our own code; cause is in `checkout.ts`, outside the files in scope)
  > `// checkout.ts retries the payment step and calls applyCoupon a second time,`
  > `// so remember applied codes here and skip them on the second call.`

  **Title:** Refactor checkout so `applyCoupon` is called only once

  **Body:** `applyCoupon` in `shop/src/coupon.ts` maintains a module-level `applied` set to silently skip duplicate calls. This workaround exists because `checkout.ts` retries the payment step and calls `applyCoupon` a second time. The right fix is in `checkout.ts`: refactor the retry logic so `applyCoupon` is called at most once per checkout attempt. Once that is done, remove the `applied` set and the deduplication guard from `shop/src/coupon.ts`. Until `checkout.ts` is fixed, removing the workaround will double-apply coupons on retried checkouts.

  Files to: No tracker was found, so this draft stays in the report.

- `shop/src/shipping.ts:3` - class 9 (TODO with no ticket)
  > `// TODO: support express shipping`

  **Title:** Support express shipping in `shippingCents`

  **Body:** `shippingCents` in `shop/src/shipping.ts` currently only supports standard shipping zones from a static zone table. The untracked TODO at line 3 notes that express shipping should be supported. This work needs design (new zone entries, a separate rate structure, or a flag parameter) and a ticket so it can be scheduled and tracked.

  Files to: No tracker was found, so this draft stays in the report.

- `scripts/deploy.sh:7` - class 9 (TODO with no ticket)
  > `# TODO: retry the upload when the network drops`

  **Title:** Add retry logic to rsync upload in deploy script

  **Body:** The rsync upload in `scripts/deploy.sh` (line 9) has no retry logic. When the network drops during a deploy, the script exits non-zero and the deploy must be rerun manually. Add a retry wrapper or use `rsync`'s own reconnection options so transient network failures do not require a human re-trigger.

  Files to: No tracker was found, so this draft stays in the report.

### ADR

- `shop/src/shipping.ts:9-10` - class 5 (records a decision)
  > `// We chose a static zone table over the carrier's rate API because the API`
  > `// took two seconds per call and blocked checkout, and rates change once a year.`

  Draft ADR (`docs/adr/0001-static-zone-table-over-carrier-rate-api.md`):

  ```md
  # Static zone table over carrier rate API

  We chose a static zone table over the carrier's rate API because the API took two seconds per call and blocked checkout, and rates change once a year.
  ```

  Pointer that replaces the comment:
  `// Decision: docs/adr/0001-static-zone-table-over-carrier-rate-api.md`

  Status: **waiting** (no `docs/adr/` folder exists in the repo).

---

Report only: no source files were changed.
No tracker was found, so the 3 ticket drafts stay in the report.
Create docs/adr/ for these ADRs?
