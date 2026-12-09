---
title: resolve-config
test_scope: RC
owns:
  - .github/actions/_ca-resolve-config/**
  - .github/actions/_libs/__tests__/unit/path.unit.spec.sh
---

## resolve-config

内部 Composite Action `_ca-resolve-config` を扱うモジュール。
品質ツール (textlint / markdownlint / jactionlint / ghalint / betterleaks) が読む設定ファイルを 1 つに決める。
候補は、明示入力 `config`、リポジトリ内の `local-config`、チェックアウト済みの `global-config` を指す。
決めたファイルの絶対パスと、その出所 (`input` / `local` / `global`) を出力する。

パスの検査は共有ライブラリ `.github/actions/_libs/path.lib.sh` の `validate_path` に任せる。
`validate_path` のテスト `_libs/__tests__/unit/path.unit.spec.sh` は本モジュールが所有する。
テスト ID は本モジュールの `test_scope: RC` と略語 `VP` で書く。

## テスト対象の略語

テストコードは、対象ごとのグループ名にグループ ID (`T-RC-<略語>`) を宣言する。

| 略語     | 対象                                       |
| -------- | ------------------------------------------ |
| `RC`     | `resolve_config` (`resolve-config.lib.sh`) |
| `ACTRC`  | `action.yml` (静的検査)                    |
| `MAINRC` | `resolve-config.sh` の `main` (functional) |
| `VP`     | `validate_path` (`_libs/path.lib.sh`)      |
