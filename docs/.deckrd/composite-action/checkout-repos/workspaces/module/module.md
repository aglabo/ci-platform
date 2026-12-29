---
title: checkout-repos
test_scope: CCR
owns:
  - .github/actions/_ca-checkout-repos/**
---

## checkout-repos

内部 Composite Action `_ca-checkout-repos` を扱うモジュール。

## Test target abbreviations

| Abbreviation | Target                         |
| ------------ | ------------------------------ |
| `RVM`        | `resolve_version_mode`         |
| `VCP`        | `validate_checkout_path`       |
| `VIF`        | `validate-inputs.sh` の `main` |
| `ACTCCR`     | `action.yml` (static checks)   |
