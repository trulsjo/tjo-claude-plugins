# tjo-claude-plugins

Personal Claude Code plugin marketplace.

| Plugin | What it does |
|---|---|
| [explainer](plugins/explainer) | `explain`: picks the clearest explanation format (prose, diagram, page, video). `make-video`: narrated 3Blue1Brown-style videos. |
| [comment-hygiene](plugins/comment-hygiene) | `audit-comments`: finds comments that do not earn their place and suggests a fix for each, grouped by fix size. `adopt-comment-standard`: installs the rubric as the repo's coding standard for comments, linked from CLAUDE.md. `setup-comment-review`: links that standard from the files code reviewers read, and reports per reviewer whether it was tested, documented or not covered. |

## Install

```
claude plugin marketplace add trulsjo/tjo-claude-plugins
claude plugin install explainer@tjo-claude-plugins
claude plugin install comment-hygiene@tjo-claude-plugins
```

Inside Claude Code: `/plugin marketplace add trulsjo/tjo-claude-plugins`, then `/plugin install explainer@tjo-claude-plugins` and `/plugin install comment-hygiene@tjo-claude-plugins`.
