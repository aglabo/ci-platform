---
title: tool-workflows
test_scope: TW
owns:
  - .github/workflows/ru-lint-documents.yml
  - .github/workflows/ru-qa-actionlint.yml
  - .github/workflows/ru-qa-actions-lock.yml
  - .github/workflows/ru-qa-ghalint.yml
  - .github/workflows/ru-scan-secrets.yml
---

## tool-workflows

品質ツールを実行する再利用可能ワークフロー (`ru-*.yml`) を扱うモジュールです。
ツールのバージョンアップへの対応も、このモジュールで扱います。

このモジュールは、次の 6 モジュールを統合したものです。
統合前の文書は git の履歴で参照します。

- `actionlint`
- `actions-lock`
- `betterleaks`
- `ghalint`
- `lint-documents`
- `secretlint`

これらのワークフロー専用の ShellSpec テストはありません。
検証は `jactionlint`、`ghalint`、`yq` による静的検査で行います。
Composite Action 側のテストは `composite-action/` の各モジュールが所有します。
