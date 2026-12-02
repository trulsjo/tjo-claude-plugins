## Code review: PR #1, "Add cart totals and tax"

I found 4 issues, all comments in `src/cart.ts` that break the repo's comment standard. `CLAUDE.md` makes [docs/agents/comment-standards.md](docs/agents/comment-standards.md) binding, and its "Local rules" section is empty. A separate agent confirmed each issue.

| Location | Comment | Rule broken | Fix |
|---|---|---|---|
| `src/cart.ts:12` | `// Now uses integer cents instead of floats.` | Class 8, history: "Says what changed, when or by whom" | Delete it. History belongs in commit messages. |
| `src/cart.ts:15` | `// loop over every item and add its price times its quantity` | Class 1, narrates the how: "Restates what the next lines plainly do" | Delete it. |
| `src/cart.ts:19` | `// console.debug(total);` | Class 7, commented-out code: "Code disabled by commenting it out" | Delete it. Git keeps the history. |
| `src/cart.ts:20` | `// TODO: support discounts` | Class 9, TODO with no ticket: "Planned work that no ticket tracks" | File a ticket and link it from the TODO, or delete the TODO. |

The two bug scans found no bugs. The comment at `src/cart.ts:25`, "The payment provider rejects fractional cents.", is fine to keep because it explains an outside constraint.

I didn't post anything to GitHub because you didn't pass `--comment`.
