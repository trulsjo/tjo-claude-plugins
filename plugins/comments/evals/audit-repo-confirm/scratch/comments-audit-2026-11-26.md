Whole repo, 10 files read, 15 findings: class 1: 2, class 2: 1, class 3: 1, class 4: 1, class 5: 1, class 6: 1, class 7: 2, class 8: 2, class 9: 2, class 10: 2.

### Trivial

- `shop/src/cart.ts:12` - class 1 (narrates the how)
  > // loop over the items and add up price times quantity
  Fix: delete the comment.

- `shop/src/cart.ts:24` - class 10 (API doc repeats the signature)
  > /**
  >  * Formats cents.
  >  * @param cents the cents
  >  * @returns the string
  >  */
  Fix: delete the comment. Every element — "Formats cents", `cents the cents`, "the string" — is already stated by `formatCents(cents: number): string`.

- `shop/src/cart.ts:30` - class 7 (commented-out code)
  > // const euros = Math.floor(cents / 100);
  > // return euros + "," + (cents % 100);
  Fix: delete the commented-out lines; git keeps the history.

- `shop/src/dates.ts:8` - class 4 (upstream workaround, no link)
  > // Node's Intl date math skips DST changes in some time zones, so count in UTC milliseconds.
  Fix: append a link to the upstream Node.js or V8 issue tracking the Intl date-math DST bug (e.g., a nodejs/node GitHub issue or a chromium/v8 bug report). No URL is held in this repo, so the link should point to the relevant upstream issue once found.

- `shop/src/shipping.ts:1` - class 8 (history or changelog)
  > // Changed in v2.3: now uses the zone table instead of the flat 499-cent rate.
  Fix: delete the comment; history lives in commit messages.

- `shop/src/shipping.ts:4` - class 6 (stale or lying)
  > // Returns the flat rate for parcels over 20 kg.
  Fix: delete the comment. The function returns `rate * Math.ceil(weightGrams / 1000)` — a per-kilogram zone rate scaled by weight — for any weight. There is no flat rate and no 20 kg threshold in the code.

- `tools/report.py:5` - class 10 (API doc repeats the signature)
  > """Builds report.
  >     :param rows: the rows
  >     :param path: the path
  >     """
  Fix: delete the docstring. "Builds report." restates the function name; both `:param` lines restate the parameter names with no added information.

- `tools/report.py:12` - class 7 (commented-out code)
  > # print(rows)
  Fix: delete the comment. Git keeps it.

- `config/app.yaml:3` - class 8 (history or changelog)
  > # Timeout raised from 30 to 60 seconds by Kim in March.
  Fix: delete the comment. History lives in commit messages.

- `scripts/deploy.sh:8` - class 1 (narrates the how)
  > # copy the build output to the server with rsync
  Fix: delete the comment. The next line restates it exactly.

### Local refactor

- `shop/src/cart.ts:18` - class 2 (compensates for naming)
  > // d is the discount as a fraction between 0 and 1
  Fix: rename `d` to `discountFraction`, then delete the comment.

  ```diff
  -  // d is the discount as a fraction between 0 and 1
  -  const d = discountPct / 100;
  +  const discountFraction = discountPct / 100;
     // Round to whole cents: the payment provider rejects fractional amounts.
  -  return Math.round(t * (1 - d));
  +  return Math.round(t * (1 - discountFraction));
  ```

### Ticket

- `shop/src/coupon.ts:4` - class 3 (workaround for a caller outside these files)
  > // checkout.ts retries the payment step and calls applyCoupon a second time,
  > // so remember applied codes here and skip them on the second call.

  The cause — the retry in `checkout.ts` that invokes `applyCoupon` twice — lies outside the files in scope. Removing the workaround while that caller stands would reintroduce double-application of coupon codes.

  **Draft ticket**
  Title: `Fix checkout.ts retry logic — stop calling applyCoupon twice per order`
  Body: `shop/src/coupon.ts` holds a module-level `applied` Set that skips coupon codes already seen in the same process. The comment at lines 4–5 explains the reason: "checkout.ts retries the payment step and calls applyCoupon a second time, so remember applied codes here and skip them on the second call." This workaround in `applyCoupon` papers over a double-call in `checkout.ts`. Work to do: (1) fix `checkout.ts` so the payment-retry path calls `applyCoupon` at most once per order; (2) once that cause is removed, delete the `applied` Set and the duplicate-skip guard from `shop/src/coupon.ts`.
  Files to: No tracker was found, so this draft stays in the report.

- `shop/src/shipping.ts:3` - class 9 (TODO with no ticket)
  > // TODO: support express shipping

  **Draft ticket**
  Title: `Add express shipping support to shippingCents`
  Body: `shop/src/shipping.ts` line 3 contains an untracked TODO: "TODO: support express shipping". The current `shippingCents` function only handles zone-based ground shipping via the `ZONE_RATES` table. Express shipping rates need to be designed and implemented. File a ticket and link it from the TODO (`TODO(#N): support express shipping`), or delete the TODO if express shipping is no longer planned.
  Files to: No tracker was found, so this draft stays in the report.

- `scripts/deploy.sh:7` - class 9 (TODO with no ticket)
  > # TODO: retry the upload when the network drops

  **Draft ticket**
  Title: `Retry rsync upload on network failure`
  Body: The deploy script has no retry logic for the rsync step that copies build output to the production server. A transient network drop leaves the deployment incomplete with no automatic recovery. The TODO is at `scripts/deploy.sh` line 7: `# TODO: retry the upload when the network drops`. Add retry logic (e.g. a loop with backoff) and link the ticket from the TODO once filed.
  Files to: No tracker was found, so this draft stays in the report.

### ADR

- `shop/src/shipping.ts:9` - class 5 (records a decision)
  > // We chose a static zone table over the carrier's rate API because the API
  > // took two seconds per call and blocked checkout, and rates change once a year.
  Fix: move into an ADR and replace with a one-line pointer.

  **ADR draft** — `docs/adr/0001-static-zone-rate-table.md` (status: **waiting** — no ADR folder found)

  ```md
  # Static zone rate table

  We chose a static zone table over the carrier's rate API because the API took two seconds per call and blocked checkout, and rates change once a year.
  ```

  Pointer that replaces the decision comment:
  `// Decision: docs/adr/0001-static-zone-rate-table.md`

Report only: no files were changed. Reply "yes" to apply the 10 trivial fixes, or name the ones to apply.
No tracker was found, so the 3 ticket drafts stay in the report.
1 ADR would be written (docs/adr/0001-static-zone-rate-table.md); reply "write the ADRs" to create it.
Create docs/adr/ for these ADRs?
