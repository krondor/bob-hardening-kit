---
name: New Pattern Request
about: Request an additional DLP pattern or rule for enterprise use
title: '[PATTERN] '
labels: enhancement, patterns
assignees: ''
---

## Pattern Category
- [ ] Credential / Private Key
- [ ] Financial Identifier (Card Number, Routing)
- [ ] National / Government ID (SSN, National Insurance)
- [ ] Cloud API Token (AWS, Azure, GCP, GitHub)
- [ ] Internal Domain / Endpoint Pattern

## Proposed Regular Expression
```regex
^YOUR_REGEX_PATTERN_HERE$
```

## Synthetic Positive Test Cases (Should Match)
- `SYNTHETIC_EXAMPLE_1`
- `SYNTHETIC_EXAMPLE_2`

## Synthetic Negative Test Cases (Should NOT Match / Benign Code)
- `BENIGN_CODE_EXAMPLE_1`
- `BENIGN_CODE_EXAMPLE_2`
