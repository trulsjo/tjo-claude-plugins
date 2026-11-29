`/tmp/audit-repo-confirm.NBRnBZ`, 10 files read, 15 findings: class 1: 2, class 2: 1, class 3: 1, class 4: 1, class 5: 1, class 6: 1, class 7: 2, class 8: 2, class 9: 2, class 10: 2.

### Trivial

- `shop/src/cart.ts:12` - class 1 (narrates the how)
  > // loop over the items and add up price times quantity
  Fix: delete the comment.

- `shop/src/cart.ts:25` - class 10 (API doc repeats the signature)
  > /** Formats cents. @param cents the cents @returns the string */
  Fix: delete the doc comment. `formatCents`, `cents`, and the return type already say everything the doc adds.

- `shop/src/cart.ts:30` - class 7 (commented-out code)
  > // const euros = Math.floor(cents / 100);
  > // return euros + "," + (cents % 100);
  Fix: delete both lines; git keeps them.

- `shop/src/dates.ts:8` - class 4 (upstream workaround, no link)
  > // Node's Intl date math skips DST changes in some time zones, so count in UTC milliseconds.
  Fix: append a link. The repo does not already hold one, so the link should point to the relevant Node.js or V8 issue tracking this Intl/DST behaviour (search the V8 issue tracker or the ECMA-262 spec section on `Date.prototype.getTime` for the specific DST-skipping report).

- `shop/src/shipping.ts:1` - class 8 (history/changelog)
  > // Changed in v2.3: now uses the zone table instead of the flat 499-cent rate.
  Fix: delete the comment; history lives in commit messages.

- `shop/src/shipping.ts:4` - class 6 (stale or lying)
  > // Returns the flat rate for parcels over 20 kg.
  Fix: delete the comment. The code applies `rate * Math.ceil(weightGrams / 1000)` for every weight; there is no 20 kg threshold and the rate is per-kg, not flat.

- `tools/report.py:5-9` - class 10 (API doc that repeats the signature)
  > """Builds report.
  >
  >     :param rows: the rows
  >     :param path: the path
  >     """
  Fix: delete the docstring.

- `tools/report.py:12` - class 7 (commented-out code)
  > # print(rows)
  Fix: delete the comment.

- `config/app.yaml:3` - class 8 (history or changelog)
  > # Timeout raised from 30 to 60 seconds by Kim in March.
  Fix: delete the comment.

- `scripts/deploy.sh:8` - class 1 (narrates the how)
  > # copy the build output to the server with rsync
  Fix: delete the comment.

### Local refactor

- `shop/src/cart.ts:18` - class 2 (compensates for naming)
  > // d is the discount as a fraction between 0 and 1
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

- `shop/src/coupon.ts:4` - class 3 (workaround for another part of this codebase)
  > // checkout.ts retries the payment step and calls applyCoupon a second time,
  > // so remember applied codes here and skip them on the second call.
  Fix: the cause is in `checkout.ts`; a ticket to fix the retry rather than the guard.

  **Ticket draft**
  Title: Remove double-call guard in applyCoupon
  Body: `shop/src/coupon.ts` holds a module-level `applied` Set and an early-return guard that exist only because `checkout.ts` retries the payment step and calls `applyCoupon` a second time (comment at line 4). The guard masks the retry rather than fixing it, and means applied codes persist for the process lifetime. Work: (1) Fix `checkout.ts` to call `applyCoupon` at most once per checkout attempt, not on each retry. (2) Once that is in place, remove the `applied` Set and the duplicate-skip guard from `shop/src/coupon.ts`.
  Files to: no tracker was found, so this draft stays in the report.

- `shop/src/shipping.ts:3` - class 9 (TODO with no ticket)
  > // TODO: support express shipping
  Fix: file a ticket and link it from the TODO (`TODO(#N): support express shipping`), or delete the TODO.

  **Ticket draft**
  Title: Support express shipping in shippingCents
  Body: `shop/src/shipping.ts:3` has an untracked TODO to support express shipping. `shippingCents` currently returns only the standard zone rate from `ZONE_RATES`; express shipping (a separate, faster delivery option with its own rates) is not implemented. Work: define express rates, extend `shippingCents` to accept a shipping-method parameter, and update callers.
  Files to: no tracker was found, so this draft stays in the report.

- `scripts/deploy.sh:7` - class 9 (TODO with no ticket)
  > # TODO: retry the upload when the network drops
  Fix: file a ticket and link it from the TODO.

  **Ticket draft**
  Title: Retry rsync upload when the network drops
  Body: The deploy script has an untracked TODO at `scripts/deploy.sh:7` to add retry logic to the rsync upload step. Currently a transient network failure causes the deployment to abort with no retry. Adding retry handling (e.g. `--partial` with a backoff loop) would make deploys resilient to brief connectivity drops.
  Files to: no tracker was found, so this draft stays in the report.

### ADR

- `shop/src/shipping.ts:9` - class 5 (records a decision)
  > // We chose a static zone table over the carrier's rate API because the API
  > // took two seconds per call and blocked checkout, and rates change once a year.
  Fix: move into an ADR and replace with a one-line pointer.

  **Draft ADR** — `docs/adr/0001-static-zone-rate-table.md` (waiting: `docs/adr/` does not exist)
  ```md
  # Static zone rate table over carrier's rate API

  We chose a static zone table over the carrier's rate API because the API took two seconds per call and blocked checkout, and rates change once a year.
  ```
  Pointer to replace the comment: `// Decision: docs/adr/0001-static-zone-rate-table.md`

Report only: no source files were changed.
