Whole repo, 10 files read, 15 findings. By class: class 1: 2, class 2: 1, class 3: 1, class 4: 1, class 5: 1, class 6: 1, class 7: 2, class 8: 2, class 9: 2, class 10: 2.

### Trivial

- `shop/src/cart.ts:12` - class 1 (narrates the how)
  > `// loop over the items and add up price times quantity`
  Fix: delete the comment.

- `shop/src/cart.ts:24-28` - class 10 (API doc that repeats the signature)
  > `/** Formats cents. @param cents the cents @returns the string */`
  Fix: delete the doc comment.

- `shop/src/cart.ts:30-31` - class 7 (commented-out code)
  > `// const euros = Math.floor(cents / 100);`
  > `// return euros + "," + (cents % 100);`
  Fix: delete; git keeps it.

- `shop/src/dates.ts:8` - class 4 (workaround for something outside our control, no link)
  > `// Node's Intl date math skips DST changes in some time zones, so count in UTC milliseconds.`
  Fix: append a link to the Node.js or V8 issue tracking DST handling in Intl / `Date` arithmetic (a search for "node intl DST date math" in the Node.js or V8 issue tracker should locate it).

- `shop/src/shipping.ts:1` - class 8 (history or changelog)
  > `// Changed in v2.3: now uses the zone table instead of the flat 499-cent rate.`
  Fix: delete; history lives in commit messages.

- `shop/src/shipping.ts:4` - class 6 (stale or lying)
  > `// Returns the flat rate for parcels over 20 kg.`
  Fix: delete; the function returns `rate * Math.ceil(weightGrams / 1000)`, which scales with weight per kilogram — no flat rate and no 20 kg threshold.

- `tools/report.py:4` - class 10 (API doc that repeats the signature)
  > ```
  > """Builds report.
  >
  > :param rows: the rows
  > :param path: the path
  > """
  > ```
  Fix: delete the docstring. The summary adds nothing to the name `build_report`, and both `:param` tags restate their parameter names with no additional fact.

- `tools/report.py:12` - class 7 (commented-out code)
  > `# print(rows)`
  Fix: delete the comment.

- `config/app.yaml:3` - class 8 (history or changelog)
  > `# Timeout raised from 30 to 60 seconds by Kim in March.`
  Fix: delete; what changed, when and by whom belongs in the commit log.

- `scripts/deploy.sh:8` - class 1 (narrates the how)
  > `# copy the build output to the server with rsync`
  Fix: delete the comment; the next line is the rsync call itself.

### Local refactor

- `shop/src/cart.ts:18` - class 2 (compensates for naming or structure)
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

### Ticket

- `shop/src/coupon.ts:4-5` - class 3 (workaround in our own code)
  > `// checkout.ts retries the payment step and calls applyCoupon a second time,`
  > `// so remember applied codes here and skip them on the second call.`

  The cause lies in `checkout.ts`, which is outside the audited files; removing the guard while `checkout.ts` still double-calls would reintroduce the bug, so no patch is offered.

  **Draft ticket**
  Title: Fix checkout.ts double-call of applyCoupon, then remove duplicate-call guard
  Body: `applyCoupon` in `shop/src/coupon.ts` holds a module-level `applied` Set (lines 4–5) that silently drops a coupon on its second call. The Set exists solely because `checkout.ts` retries the payment step and calls `applyCoupon` twice with the same code. Work to do: (1) fix `checkout.ts` to call `applyCoupon` at most once per checkout attempt; (2) once that is done, delete the `applied` Set and its guard from `coupon.ts`.
  Files to: no tracker was found (the repo has no git remote), so this draft stays in the report.

- `shop/src/shipping.ts:3` - class 9 (TODO with no ticket)
  > `// TODO: support express shipping`
  Fix: file a ticket and link it from the TODO.

  **Draft ticket**
  Title: Support express shipping in shippingCents
  Body: `shippingCents` in `shop/src/shipping.ts` has an untracked TODO (line 3) to add express shipping. Currently the function supports only the standard zone-rate calculation. File a ticket, then update the TODO to reference it: `// TODO(#NNN): support express shipping`.
  Files to: no tracker was found (the repo has no git remote), so this draft stays in the report.

- `scripts/deploy.sh:7` - class 9 (TODO with no ticket)
  > `# TODO: retry the upload when the network drops`
  Fix: file a ticket and link it from the TODO.

  **Draft ticket**
  Title: deploy.sh: retry rsync upload on network failure
  Body: The deploy script's rsync call (line 9 of `scripts/deploy.sh`) has no retry logic. When the network drops mid-upload the deploy exits non-zero and the server may be left with a partially synced build. Add retry handling — a loop, `--timeout` with a wrapper, or a tool such as `rsync-retry` — so transient drops do not require a manual re-run. Located at `scripts/deploy.sh:7`.
  Files to: no tracker was found (the repo has no git remote), so this draft stays in the report.

### ADR

- `shop/src/shipping.ts:9-10` - class 5 (records a decision)
  > `// We chose a static zone table over the carrier's rate API because the API`
  > `// took two seconds per call and blocked checkout, and rates change once a year.`
  Fix: move into an ADR and replace the comment with a one-line pointer.

  **Draft ADR** — `docs/adr/0001-static-zone-rate-table.md` (waiting: `docs/adr/` does not exist)
  ```md
  # Static zone rate table over carrier rate API

  We chose a static zone table over the carrier's rate API because the API took two seconds per call and blocked checkout, and rates change once a year.
  ```
  Pointer that replaces the comment: `// Decision: docs/adr/0001-static-zone-rate-table.md`

---

Report only: no source files were changed.
Reply "yes" to apply the 10 trivial fixes, or name the ones to apply.

No tracker was found, so the 3 ticket drafts stay in the report.
1 ADR would be written to `docs/adr/0001-static-zone-rate-table.md`; a yes to it creates the file and replaces the decision comment with its pointer.
Create `docs/adr/` for these ADRs?
