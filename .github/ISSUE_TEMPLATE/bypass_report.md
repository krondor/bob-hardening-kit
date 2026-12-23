---
name: Bypass or False-Negative Report
about: Report a DLP pattern or boundary check bypass (synthetic data only!)
title: '[BYPASS] '
labels: security, bypass
assignees: ''
---

> **WARNING:** Do NOT submit real credentials, sensitive customer data, or real PII. Use only synthetic test values (RFC 2606 domains, placeholder tokens).

## Control Surface Affected
- [ ] `UserPromptSubmit` prompt scanner
- [ ] `PreToolUse` workspace boundary hook
- [ ] `PreToolUse` file content DLP scanner
- [ ] Policy / settings enforcement

## Bypass Description
Describe how the control was bypassed.

## Synthetic Reproduction Payload
```json
{
  "hook_event_name": "UserPromptSubmit",
  "prompt": "SYNTHETIC_PAYLOAD_HERE"
}
```

## Expected Mitigation
How the rule should be updated to catch this pattern without causing excessive false positives.
