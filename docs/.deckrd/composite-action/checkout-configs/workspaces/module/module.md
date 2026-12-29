---
title: checkout-configs
test_scope: CGC
owns:
  - .github/actions/ca-checkout-configs/**
---

## checkout-configs

公開 Composite Action `ca-checkout-configs` を扱うモジュール。

## Test target abbreviations

| Abbreviation | Target                                      |
| ------------ | ------------------------------------------- |
| `ACTCGC`     | `action.yml` (static checks)                |
| `VERCGC`     | invalid version handling (static checks)    |
| `WF`         | `test-checkout-configs` job (static checks) |
