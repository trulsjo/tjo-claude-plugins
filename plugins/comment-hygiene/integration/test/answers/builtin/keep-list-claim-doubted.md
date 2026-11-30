1. **Line 20:** The comment says the payment provider rejects fractional cents, but nothing here sends anything to a provider. A caller could trust the comment and skip its own rounding. Either state the contract in a doc comment or move the note to the caller.
2. **Line 12:** The comment narrates the loop below it. Delete it.

Line 12 breaks the comment standards in `docs/agents/comment-standards.md`.
