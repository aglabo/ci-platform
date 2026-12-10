---
title: setup-tool
test_scope: ST
owns:
  - .github/actions/ca-setup-tool/**
  - .github/actions/_libs/__tests__/unit/normalize-version.unit.spec.sh
  - .github/actions/_libs/__tests__/unit/validation.unit.spec.sh
---

## setup-tool

公開 Composite Action `ca-setup-tool` のツール導入を扱うモジュール。
GitHub Releases からツールの tar.gz をダウンロードし、sha256 チェックサムを検証する。
展開したバイナリを `RUNNER_TEMP/bin` に配置して `PATH` に追加する。
対象は Linux (ubuntu runner) のみで、CPU アーキテクチャは `RUNNER_ARCH` から自動検出する。
共有ライブラリ `.github/actions/_libs/` のテストの一部も、ファイル単位で本モジュールが所有する。
対象は `normalize_version`、`validate_symbol`、`validate_repo`、`validate_version` のテストを指す。

## テスト対象の略語

| 略語      | 対象                                     |
| --------- | ---------------------------------------- |
| `NVR`     | `normalize_version`                      |
| `VSY`     | `validate_symbol`                        |
| `VRP`     | `validate_repo`                          |
| `VVR`     | `validate_version`                       |
| `DAST`    | `detect_arch`                            |
| `SDR`     | `setup_dirs`                             |
| `BURL`    | `build_url`                              |
| `RAS`     | `resolve_assets`                         |
| `DLT`     | `download_tool`                          |
| `VCS`     | `verify_checksum`                        |
| `FAS`     | `_fetch_assets`                          |
| `FCU`     | `_find_checksum_url`                     |
| `EXI`     | `extract_install`                        |
| `CLN`     | `cleanup`                                |
| `MAINST`  | `setup-tool.sh` の `main` (unit)         |
| `MAINSTF` | `setup-tool.sh` の `main` (functional)   |
| `ACTST`   | `action.yml`                             |
| `SYSST`   | 実 GitHub Releases でのツール導入        |
