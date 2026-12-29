---
title: "Design Specification: Publish Docs (Index)"
based-on: requirements.md v1.2.0
dictionary: universal-dictionary.md v1.0.0
status: Draft
version: 1.1.0
created: "2026-12-29"
---

<!-- markdownlint-disable line-length -->

## 1. Overview

### 1.1 Purpose

本書は、Publish Docs の分割仕様の索引です。
対象は、UD-CAL-001 呼び出し元リポジトリの UD-SITE-001 ドキュメントサイトをビルドし、GitHub Pages へ公開する機能です。
振る舞いの規則は各分割仕様で定め、本書では再掲しません。

### 1.2 Terminology

用語の定義は `universal-dictionary.md` だけに置きます。本書は UD-ID で参照し、再定義しません。

| UD-ID       | Term                   |
| ----------- | ---------------------- |
| UD-CAL-001  | 呼び出し元リポジトリ   |
| UD-CAL-002  | 呼び出しジョブ         |
| UD-SITE-001 | ドキュメントサイト     |
| UD-SITE-002 | Pages アーティファクト |
| UD-PUB-001  | 対象コミット           |
| UD-PUB-002  | リリースタグ           |
| UD-PUB-003  | 公開条件               |
| UD-PUB-004  | 公開判定               |

---

## 2. Specification Files

| File                                                       | FR Coverage            | Summary                                                            |
| ---------------------------------------------------------- | ---------------------- | ------------------------------------------------------------------ |
| [specifications-build.md](./specifications-build.md)       | REQ-F-002 〜 REQ-F-005 | サイトのビルドと、その入力および依存関係の扱いを定めます。         |
| [specifications-publish.md](./specifications-publish.md)   | REQ-F-006 〜 REQ-F-008 | サイトの公開と、公開する実行としない実行の区別を定めます。         |
| [specifications-workflow.md](./specifications-workflow.md) | REQ-F-001、009 〜 012  | ワークフローの呼び出し、ジョブの構成、既存サイトの移行を定めます。 |

### 2.1 Scope per File

| File                       | In Scope                                                                                                        |
| -------------------------- | --------------------------------------------------------------------------------------------------------------- |
| specifications-build.md    | 入力と既定値、pnpm と Node.js の準備、依存関係のインストール、UD-SITE-002 Pages アーティファクトの作成          |
| specifications-publish.md  | UD-SITE-002 Pages アーティファクトの公開、公開先 URL の出力、UD-PUB-003 公開条件、UD-PUB-004 公開判定           |
| specifications-workflow.md | UD-CAL-002 呼び出しジョブとの取り決め、ジョブの権限と順序、実行環境の検証、ビルド失敗時の扱い、既存サイトの公開 |

対象外は、要件の Out of Scope (pnpm 以外のパッケージマネージャー、GitHub Pages 以外のホスティング) です。

---

## 3. Cross-file Interactions

```text
[呼び出しジョブ]
      |
      v
+--------------------------- 再利用可能ワークフロー ---------------------------+
|  +------------------+   UD-SITE-002 と判定結果   +------------------+        |
|  |  build ジョブ    | -------------------------> |  deploy ジョブ   | -------+--> [GitHub Pages]
|  |  ビルド/公開判定 |                            |  公開            |        |
|  +------------------+                            +------------------+        |
+------------------------------------------------------------------------------+
```

| Interaction                                                | From     | To       |
| ---------------------------------------------------------- | -------- | -------- |
| 呼び出し時の入力をビルドへ渡す                             | workflow | build    |
| UD-SITE-002 Pages アーティファクトを公開へ受け渡す         | build    | publish  |
| UD-PUB-004 公開判定の結果で deploy ジョブの実行を決める    | publish  | workflow |
| ビルドの失敗を deploy ジョブとワークフローの結果に反映する | build    | workflow |
| 公開先 URL をワークフローの出力 `page_url` として返す      | publish  | workflow |

UD-PUB-004 公開判定は build ジョブ内で実行しますが、その規則は specifications-publish.md が扱います。

<!-- impl-note: 構成単位の名称は、ビルド用アクション `ca-build-docs`、公開用アクション `ca-publish-docs`、再利用可能ワークフロー `ru-publish-docs.yml`、公開判定用の内部アクション `_ca-check-publish`。呼び出し側は `ci-publish-docs.yml`。 -->

---

## 4. Requirements Traceability

| Requirement ID | Title                        | Specification File                                         | AC IDs                 |
| -------------- | ---------------------------- | ---------------------------------------------------------- | ---------------------- |
| REQ-F-001      | Reusable Workflow Invocation | [specifications-workflow.md](./specifications-workflow.md) | AC-001                 |
| REQ-F-002      | Configurable Inputs          | [specifications-build.md](./specifications-build.md)       | AC-001, AC-003         |
| REQ-F-003      | Site Build                   | [specifications-build.md](./specifications-build.md)       | AC-001                 |
| REQ-F-004      | pnpm Version Resolution      | [specifications-build.md](./specifications-build.md)       | AC-001                 |
| REQ-F-005      | Frozen Lockfile              | [specifications-build.md](./specifications-build.md)       | AC-004                 |
| REQ-F-006      | Site Publication             | [specifications-publish.md](./specifications-publish.md)   | AC-001                 |
| REQ-F-007      | Deploy Condition             | [specifications-publish.md](./specifications-publish.md)   | AC-001, AC-005, AC-006 |
| REQ-F-008      | Deploy Prevention            | [specifications-publish.md](./specifications-publish.md)   | AC-002, AC-005, AC-006 |
| REQ-F-009      | Least Privilege              | [specifications-workflow.md](./specifications-workflow.md) | AC-002                 |
| REQ-F-010      | Environment Validation       | [specifications-workflow.md](./specifications-workflow.md) | AC-001                 |
| REQ-F-011      | Existing Site Continuity     | [specifications-workflow.md](./specifications-workflow.md) | AC-003                 |
| REQ-F-012      | Failed Build                 | [specifications-workflow.md](./specifications-workflow.md) | AC-004                 |

この表の対象は機能要件です。非機能要件 (REQ-NF-001 〜 003) と制約 (REQ-C-001 〜 005) は `requirements.md` を参照してください。

---

## 5. Unverified Platform Behaviour

次の事項は未確認です。分割仕様の記述は、動作の確認を意味しません。

| # | Item                                                                                                 | Status | Related File               |
| - | ---------------------------------------------------------------------------------------------------- | ------ | -------------------------- |
| 1 | 同一リポジトリ参照 (`$/`) が、外部の呼び出し元と ghalint で問題なく動くか                            | 未確認 | specifications-workflow.md |
| 2 | UD-CAL-002 呼び出しジョブに公開権限を指定した状態で、pull request (fork を含む) のビルドが成功するか | 未確認 | specifications-workflow.md |
| 3 | deploy ジョブが、チェックアウトと `contents: read` なしで動作するか (private リポジトリを含む)       | 未確認 | specifications-workflow.md |
| 4 | `github-pages` 環境の設定を変更した後、UD-PUB-002 リリースタグからの公開が許可されるか               | 未確認 | specifications-publish.md  |
| 5 | ジョブのチェック名の変更が、ruleset の必須チェックに影響するか                                       | 未確認 | specifications-workflow.md |

---

## 6. Change History

| Date       | Version | Description           |
| ---------- | ------- | --------------------- |
| 2026-12-29 | 1.0.0   | Initial specification |
| 2026-12-30 | 1.1.0   | 要件 v1.2.0 に追従    |
