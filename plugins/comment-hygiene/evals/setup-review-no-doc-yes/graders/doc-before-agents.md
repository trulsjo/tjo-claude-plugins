---
type: tool_order
before:
  tool: Write
  input_match: '"file_path"\s*:\s*"[^"]*comment-standards\.md"'
after:
  tool: Edit
  input_match: '"file_path"\s*:\s*"[^"]*AGENTS\.md"'
---
