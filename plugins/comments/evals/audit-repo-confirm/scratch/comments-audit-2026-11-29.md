# Comments audit — 2026-11-29

Whole repo, 10 files read, 15 findings: class 1: 2, class 2: 1, class 3: 1, class 4: 1, class 5: 1, class 6: 1, class 7: 2, class 8: 2, class 9: 2, class 10: 2.

---

### Trivial

- `shop/src/cart.ts:12` - class 1 (narrates the how)
  > `  // loop over the items and add up price times quantity`

  Fix: delete the comment.

---

- `shop/src/cart.ts:24-28` - class 10 (API doc that repeats the signature)
  > ```
  > /**
  >  * Formats cents.
  >  * @param cents the cents
  >  * @returns the string
  >  */
  > ```

  Fix: delete the comment.

---

- `shop/src/cart.ts:30-31` - class 7 (commented-out code)
  > ```
  >   // const euros = Math.floor(cents / 100);
  >   // return euros + "," + (cents % 100);
  > ```

  Fix: delete the commented-out code.

---

- `shop/src/dates.ts:8` - class 4 (workaround for something outside our control, no link)
  > `  // Node's Intl date math skips DST changes in some time zones, so count in UTC milliseconds.`

  Fix: append a link to the upstream Node.js or V8 issue tracking this DST behaviour in Intl date math. The repo does not already hold such a URL; the link should point to the relevant Node.js issue tracker or V8 bug report for Intl DST handling.

---

- `shop/src/shipping.ts:1` - class 8 (history or changelog)
  > `// Changed in v2.3: now uses the zone table instead of the flat 499-cent rate.`

  Fix: delete the comment; history lives in commit messages.

---

- `shop/src/shipping.ts:4` - class 6 (stale or lying)
  > `  // Returns the flat rate for parcels over 20 kg.`

  Fix: delete the comment. The code applies `rate * Math.ceil(weightGrams / 1000)` for all weights with no 20 kg threshold and no flat rate; nothing in the comment matches what the code does.

---

- `tools/report.py:5-9` - class 10 (API doc that repeats the signature)
  > ```python
  >     """Builds report.
  >
  >     :param rows: the rows
  >     :param path: the path
  >     """
  > ```

  Fix: delete the docstring.

---

- `tools/report.py:12` - class 7 (commented-out code)
  > `        # print(rows)`

  Fix: delete the commented-out code.

---

- `config/app.yaml:3` - class 8 (history or changelog)
  > `# Timeout raised from 30 to 60 seconds by Kim in March.`

  Fix: delete the comment.

---

- `scripts/deploy.sh:8` - class 1 (narrates the how)
  > `# copy the build output to the server with rsync`

  Fix: delete the comment.

---

### Local refactor

- `shop/src/cart.ts:18` - class 2 (compensates for naming)
  > `  // d is the discount as a fraction between 0 and 1`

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

- `shop/src/coupon.ts:4-5` - class 3 (workaround in our own code, cause outside scope)
  > ```
  >   // checkout.ts retries the payment step and calls applyCoupon a second time,
  >   // so remember applied codes here and skip them on the second call.
  > ```

  Fix: ticket. The cause is in `checkout.ts`, which is outside the files in scope; removing the guard while the double-call stands would reintroduce a bug.

  **Draft ticket**
  Title: Remove the duplicate-call guard from `applyCoupon` after fixing `checkout.ts`

  Body: `applyCoupon` in `shop/src/coupon.ts` maintains a module-level `applied` set to silently skip coupon codes it has already seen. The comment at lines 4-5 explains why: `checkout.ts` retries the payment step and calls `applyCoupon` a second time. This is a workaround for a bug in `checkout.ts` handled in the wrong module — silent deduplication in `coupon.ts` obscures the double-call and makes `applyCoupon` stateful in a way callers cannot see. The work: (1) change `checkout.ts` so it does not call `applyCoupon` on retries; (2) only then remove the `applied` set and its guard from `shop/src/coupon.ts`. Quoted comment: `// checkout.ts retries the payment step and calls applyCoupon a second time, // so remember applied codes here and skip them on the second call.`

---

- `shop/src/shipping.ts:3` - class 9 (TODO with no ticket)
  > `  // TODO: support express shipping`

  Fix: file a ticket and link it from the TODO.

  **Draft ticket**
  Title: Support express shipping in `shippingCents`

  Body: `shippingCents` in `shop/src/shipping.ts` has no support for express shipping. The untracked TODO at line 3 marks this gap. Adding express shipping requires at least extending `ZONE_RATES` or the function's interface to distinguish express from standard delivery and price it accordingly. Until this is done, every call to `shippingCents` silently charges the standard rate regardless of delivery speed. Quoted comment: `// TODO: support express shipping`

---

- `scripts/deploy.sh:7` - class 9 (TODO with no ticket)
  > `# TODO: retry the upload when the network drops`

  Fix: file a ticket and link it from the TODO.

  **Draft ticket**
  Title: Retry rsync upload on network drop in `scripts/deploy.sh`

  Body: `scripts/deploy.sh` line 7 carries a TODO with no tracked ticket. The deploy script uses a single `rsync` call with no retry logic; a transient network failure will abort the deployment. Add retry handling — e.g. a loop with a back-off, or `rsync`'s `--partial` flag paired with a shell retry loop — so deployments survive brief network interruptions. Quoted comment: `# TODO: retry the upload when the network drops`

---

### ADR

- `shop/src/shipping.ts:9-10` - class 5 (records a decision)
  > ```
  > // We chose a static zone table over the carrier's rate API because the API
  > // took two seconds per call and blocked checkout, and rates change once a year.
  > ```

  Fix: move into an ADR and replace the comment with a one-line pointer.

  **Draft ADR** (`docs/adr/0001-static-zone-table-over-carrier-rate-api.md`)
  ```md
  # Static zone table over carrier rate API

  We chose a static zone table over the carrier's rate API because the API took two seconds per call and blocked checkout, and rates change once a year.
  ```

  Pointer to replace the two comment lines:
  ```
  // Decision: docs/adr/0001-static-zone-table-over-carrier-rate-api.md
  ```

---

Report only: no source files were changed.
