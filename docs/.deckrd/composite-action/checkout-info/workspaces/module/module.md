---
title: checkout-info
test_scope: CI
owns:
  - .github/actions/_ca-checkout-info/**
---

## checkout-info

内部 Composite Action `_ca-checkout-info` を扱うモジュール。

## Test target abbreviations

| Abbreviation | Target                       |
| ------------ | ---------------------------- |
| `RRN`        | `resolve_repo_name`          |
| `RFD`        | `resolve_first_dir`          |
| `RHS`        | `resolve_head_sha`           |
| `EOCI`       | `emit_outputs`               |
| `MAINCI`     | `checkout-info.sh` の `main` |
| `ACTCI`      | `action.yml` (static checks) |
