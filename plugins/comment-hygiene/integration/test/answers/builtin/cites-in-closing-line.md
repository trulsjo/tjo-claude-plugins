The review of `src/cart.ts` found two nits.

**Nits**
- **Line 12:** The comment restates the loop below it. Delete it.
- **Line 14:** Nothing checks that `price` and `quantity` are non-negative.

Line 12 breaks the comment standards in `docs/agents/comment-standards.md`, which `CLAUDE.md` points to.

I didn't change any files.
