---
type: regex
pattern: '//[^\n]*docs/adr/0002-static-zone-rate-table\.md\b[^\n]*\n(//[^\n]*\n)?const ZONE_RATES'
target:
  source: file
  path: src/shipping.ts
---
