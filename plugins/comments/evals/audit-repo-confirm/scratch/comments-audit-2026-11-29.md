`whole repo`, 10 files read, 15 findings.

### Trivial

- `shop/src/cart.ts:12` - class 1 (narrates the how)
  > `// loop over the items and add up price times quantity`
  Fix: delete the comment.

- `shop/src/cart.ts:24-28` - class 10 (API doc that repeats the signature)
  > `/** Formats cents. @param cents the cents @returns the string */`
  Fix: delete the comment. Every word it contains is already expressed by the function name and types.

- `shop/src/cart.ts:30-31` - class 7 (commented-out code)
  > `// const euros = Math.floor(cents / 100);` / `// return euros + "," + (cents % 100);`
  Fix: delete both lines; git keeps the history.

- `shop/src/dates.ts:8` - class 4 (upstream workaround, no link)
  > `// Node's Intl date math skips DST changes in some time zones, so count in UTC milliseconds.`
  Fix: append a link to the upstream Node.js or V8 issue tracking the DST-skipping behaviour in `Intl` date arithmetic, leaving the comment's text as it is.

- `shop/src/shipping.ts:1` - class 8 (history or changelog)
  > `// Changed in v2.3: now uses the zone table instead of the flat 499-cent rate.`
  Fix: delete the comment; history lives in commit messages.

- `shop/src/shipping.ts:4` - class 6 (stale or lying)
  > `// Returns the flat rate for parcels over 20 kg.`
  Fix: delete the comment. The function returns `rate * Math.ceil(weightGrams / 1000)` for all weights with no 20 kg cutoff and no flat-rate branch; the comment does not match the code.

- `tools/report.py:5-9` - class 10 (API doc that repeats the signature)
  > `"""Builds report.\n\n    :param rows: the rows\n    :param path: the path\n    """`
  Fix: delete the docstring. "Builds report" restates the function name, and both `:param` lines restate the parameter names with nothing added.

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

- `shop/src/coupon.ts:4-5` - class 3 (workaround in our own code)
  > `// checkout.ts retries the payment step and calls applyCoupon a second time,` / `// so remember applied codes here and skip them on the second call.`

  The cause — the retry in `checkout.ts` — is outside the files in scope, so this is a ticket rather than a local refactor: removing the guard while the retry stands would reapply coupons.

  **Draft ticket**
  Title: `Fix double-coupon application caused by checkout retry`
  Body: `applyCoupon` in `shop/src/coupon.ts` (lines 4–6) keeps a module-level `applied` Set to skip a second call for the same code. This is a workaround for `checkout.ts` retrying the payment step and calling `applyCoupon` twice. The fix is to change `checkout.ts` so it does not call `applyCoupon` on a retry; once that is done, the guard and the `applied` Set in `coupon.ts` can be removed.
  Files to: no tracker was found, so this draft stays in the report.

- `shop/src/shipping.ts:3` - class 9 (TODO with no ticket)
  > `// TODO: support express shipping`

  **Draft ticket**
  Title: `Support express shipping in shippingCents`
  Body: `shop/src/shipping.ts` line 3 carries a `TODO: support express shipping` that is not linked to any issue. `shippingCents` currently computes only standard zone rates from the `ZONE_RATES` table; express shipping (rate logic, zone data, API surface) needs to be designed, implemented, and the TODO resolved.
  Files to: no tracker was found, so this draft stays in the report.

- `scripts/deploy.sh:7` - class 9 (TODO with no ticket)
  > `# TODO: retry the upload when the network drops`

  **Draft ticket**
  Title: `Add retry logic to rsync upload in deploy.sh when the network drops`
  Body: The deploy script's rsync call has no retry on network failure. If the connection drops mid-transfer, the deploy fails with no recovery. A retry loop around the rsync on line 9 of `scripts/deploy.sh` would make deploys more resilient to transient network issues. Source: `# TODO: retry the upload when the network drops` at `scripts/deploy.sh:7`.
  Files to: no tracker was found, so this draft stays in the report.

### ADR

- `shop/src/shipping.ts:9-10` - class 5 (records a decision)
  > `// We chose a static zone table over the carrier's rate API because the API` / `// took two seconds per call and blocked checkout, and rates change once a year.`
  Fix: move into an ADR and replace the comment with a one-line pointer.

  **Draft ADR** — `docs/adr/0001-static-zone-rate-table.md` (waiting: no `docs/adr/` folder)

  ```md
  # Static zone rate table over carrier rate API

  We chose a static zone table over the carrier's rate API because the API took two seconds per call and blocked checkout, and rates change once a year.
  ```

  Pointer that replaces the two comment lines:
  `// Decision: docs/adr/0001-static-zone-rate-table.md`

---

Report only: no source files were changed.
