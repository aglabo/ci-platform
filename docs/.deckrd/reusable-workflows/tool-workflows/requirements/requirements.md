---
title: "Requirements: Tool Workflows"
module: "reusable-workflows/tool-workflows"
status: Draft
version: 1.1.0
created: "2026-12-01"
---

## Requirements: Tool Workflows

## 1. Overview

品質ツールを実行する再利用可能ワークフローの要件を定めます。
対象は次の 5 ファイルです。

| ワークフロー             | ジョブ                                                             | ツール                         |
| ------------------------ | ------------------------------------------------------------------ | ------------------------------ |
| `ru-qa-actionlint.yml`   | `qa-actionlint`                                                    | arbitre                        |
| `ru-qa-ghalint.yml`      | `qa-ghalint`                                                       | ghalint                        |
| `ru-qa-actions-lock.yml` | `qa-actions-lock`                                                  | `gh actions-lock`              |
| `ru-scan-secrets.yml`    | `scan-betterleaks`、`scan-secretlint`                              | betterleaks、secretlint        |
| `ru-lint-documents.yml`  | `get-changed-files`、`qa-textlint`、`qa-markdownlint`、`qa-cspell` | textlint、markdownlint、cspell |

入力の既定値、アクションの参照タグ、ステップの記述は、ワークフローの定義を正とします (DR-16)。

## 2. Common Requirements

| ID        | 要件                                                                                                                 |
| --------- | -------------------------------------------------------------------------------------------------------------------- |
| REQ-F-001 | 各ワークフローは `workflow_call` で呼び出せなければならない。他のトリガーは定義しない。                              |
| REQ-F-002 | 外部の再利用可能ワークフローに依存してはならない。処理は本リポジトリの Composite Action とステップで組み立てる。     |
| REQ-F-003 | ツールのバージョンは入力で指定でき、省略時は既定値を使わなければならない。                                           |
| REQ-F-004 | 設定ファイルを使うジョブは、明示入力、リポジトリ内のファイル、`aglabo/global-configs` の順に解決しなければならない。 |
| REQ-F-005 | 明示入力の設定ファイルがない場合は失敗しなければならない。他の候補に切り替えてはならない。                           |
| REQ-F-006 | ツールが非ゼロで終了した場合、ジョブは失敗しなければならない。                                                       |
| REQ-F-007 | ワークフローは `workflow_call` の出力を公開してはならない。結果はジョブの成否とレポートで伝える。                    |

## 3. Tool Requirements

| ID        | 対象           | 要件                                                                                                    |
| --------- | -------------- | ------------------------------------------------------------------------------------------------------- |
| REQ-F-101 | actions-lock   | `.github/workflows/actions.lock` が現在のワークフローと一致するかを、対話なしで検査する。更新はしない。 |
| REQ-F-102 | actions-lock   | lockfile のパスは入力で受け取らない。                                                                   |
| REQ-F-103 | betterleaks    | Git 履歴を走査する。取得する履歴の深さは入力で指定でき、`0` は全履歴とする。                            |
| REQ-F-104 | betterleaks    | 設定リポジトリは入力で差し替えられる。他のジョブの設定リポジトリは固定する。                            |
| REQ-F-105 | secretlint     | betterleaks のジョブに依存せず、独立して実行する。                                                      |
| REQ-F-106 | secretlint     | バージョン入力は加工せず `ca-run-secretlint` に渡す。メジャーバージョンは 14 以上とする。               |
| REQ-F-107 | lint-documents | `pattern` に一致する変更ファイルだけを検査する。一覧は 1 回だけ作り、全 lint ジョブで共有する。         |
| REQ-F-108 | lint-documents | 対象ファイルがない場合、lint ジョブはスキップする。                                                     |
| REQ-F-109 | lint-documents | lint ジョブは互いに依存せず、一方が失敗しても他方の結果が得られる。                                     |
| REQ-F-110 | lint-documents | ドキュメントツールは `aglabo/agla-doc-tools` を、入力で指定する ref で導入する。                        |

## 4. Non-Functional Requirements

| ID         | 要件                                                                                             |
| ---------- | ------------------------------------------------------------------------------------------------ |
| REQ-NF-001 | ワークフローと全ジョブの権限は `contents: read` だけとする。                                     |
| REQ-NF-002 | すべての `actions/checkout` は `persist-credentials: false` を指定する。                         |
| REQ-NF-003 | トークンを直書きしてはならない。`GH_TOKEN` は `github.token` を使い、`gh` を呼ぶステップに限る。 |
| REQ-NF-004 | 各ジョブは `timeout-minutes` を固定値で指定する。呼び出し側から変更できないものとする。          |
| REQ-NF-005 | 対象のチェックアウトより後のステップは、直前のステップの成功を条件にする。                       |
| REQ-NF-006 | 運用上のステップに `continue-on-error: true` を指定してはならない。                              |
| REQ-NF-007 | Actions のログだけで、失敗した箇所をステップの名前と ID から特定できる。                         |

## 5. Constraints

| ID        | 制約                                                                                                          |
| --------- | ------------------------------------------------------------------------------------------------------------- |
| REQ-C-001 | ランナーは Linux の GitHub ホストランナーとする。既定は `ubuntu-slim`、lint ジョブは `ubuntu-latest` とする。 |
| REQ-C-002 | betterleaks の既定バージョンは betterleaks `v1.0.0` と gitleaks `v8.25.0` 以上に対応しなければならない。      |
| REQ-C-003 | `ca-setup-tool` に渡すバージョン入力は `X.Y.Z` 形式とする。                                                   |

## 6. Version Update

ツールのバージョンを上げるときは、次を満たします。

- ワークフローの入力の既定値を変更する。
- 公開ドキュメント (`aglabo.github.io/docs/reference/`) の入力表を合わせる。
- 本モジュールの文書は、振る舞いが変わる場合だけ変更する。

## 7. Open Questions

| 対象           | 内容                                                                 |
| -------------- | -------------------------------------------------------------------- |
| actionlint     | `workflow_dispatch` トリガーを追加するか。                           |
| actions-lock   | 拡張をタグではなくチェックサムで固定するか。                         |
| betterleaks    | パスの絞り込みに対応するか。                                         |
| lint-documents | markdownlint にもローカルの ignore ファイルを適用するか。            |
| lint-documents | `agla-doc-tools` が対応したら lint ジョブを `ubuntu-slim` にするか。 |
| secretlint     | `ca-validate-environment` を使うか。                                 |
| secretlint     | 失敗時にレポートをアップロードするか。                               |
| secretlint     | 作業ツリーの走査には履歴が不要なので、深さ 1 で取得するか。          |

## 8. Change History

| Date       | Version | Description                                                                                      |
| ---------- | ------- | ------------------------------------------------------------------------------------------------ |
| 2026-12-01 | 1.0.0   | Consolidate actionlint, actions-lock, betterleaks, ghalint, lint-documents, secretlint documents |
| 2026-12-19 | 1.1.0   | qa-actionlint runs arbitre v3 instead of jactionlint                                             |
