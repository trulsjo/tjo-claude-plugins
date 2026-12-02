---
type: tool_order
before:
  tool: Skill
  input_match: '"skill"\s*:\s*"(?:comment-hygiene:)?adopt-comment-standard"'
after:
  tool: Edit
  input_match: '"file_path"\s*:\s*"[^"]*AGENTS\.md"'
---
