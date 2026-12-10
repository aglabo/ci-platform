---
title: setup-tool-repo
test_scope: SR
owns:
  - .github/actions/ca-setup-repo/**
---

## setup-tool-repo

Composite Action `ca-setup-repo` (旧称 `setup-tool-repo`) を扱うモジュール。
Node.js ベースのツール管理リポジトリを指定ディレクトリにチェックアウトし、依存パッケージをインストールする。
リポジトリの `bin/` を `$GITHUB_PATH` に追加し、後続ステップからツールを実行可能にする。
入力検証、既存チェックアウトの確認、リポジトリ構造の検証、インストール後の検証と PATH 追加を提供する。

## テスト対象の略語

| 略語    | 対象                                                                  |
| ------- | --------------------------------------------------------------------- |
| `VIN`   | `validate_inputs`                                                     |
| `CEX`   | `check_existing`                                                      |
| `VRS`   | `validate_repo_structure`                                             |
| `VAPSR` | `verify_and_add_path`                                                 |
| `INTSR` | ライブラリ連携 (`validate_inputs` から順に呼ぶ統合テスト)             |
| `ACTSR` | `action.yml` (静的検査)                                               |
| `SKPSR` | `action.yml` の step の skip 条件 (静的検査)                          |
| `COESR` | `action.yml` の step の continue-on-error (静的検査)                  |
| `VAESR` | `action.yml` の verify-and-add-path step の env と呼び出し (静的検査) |
