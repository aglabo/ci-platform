---
title: "ci-platform Release Notes v0.9.2"
version: "0.9.2"
date: 2026-12-01
tags:
  - release
  - reusable-workflows
summary: >
  This release updates the default tool versions of ca-run-secretlint, ru-qa-actionlint, and ru-scan-secrets
---

## ci-platform v0.9.2 - 2026-12-01

`ca-run-secretlint`、`ru-qa-actionlint`、`ru-scan-secrets` が使用するツールのデフォルトバージョンを更新しました。

## 主な変更

### ツールのデフォルトバージョンの更新

| 対象                | 入力                 | ツール      | 変更前 | 変更後 |
| ------------------- | -------------------- | ----------- | ------ | ------ |
| `ca-run-secretlint` | `secretlint-version` | secretlint  | 14.0.1 | 14.1.0 |
| `ru-qa-actionlint`  | `version`            | jactionlint | 2.6.0  | 2.7.0  |
| `ru-scan-secrets`   | `version`            | betterleaks | 1.10.0 | 1.10.1 |
| `ru-scan-secrets`   | `secretlint-version` | secretlint  | 14.0.1 | 14.1.0 |

### ドキュメントの更新

- `ru-scan-secrets` のリファレンスに記載している betterleaks と secretlint のデフォルトバージョンを更新しました。

## 移行時の注意

- 参照タグを `v0.9.2` に更新してください。
- バージョンの入力を指定していない場合は、新しいデフォルトバージョンが使用されます。
- 以前のバージョンを使い続ける場合は、上記の表の入力に変更前のバージョンを指定してください。
