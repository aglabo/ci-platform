---
title: "Design Specification: Publish Docs - Workflow"
based-on: requirements.md v1.1.0
dictionary: universal-dictionary.md v1.0.0
status: Draft
version: 1.0.0
created: "2026-12-29"
---

<!-- markdownlint-disable line-length -->

> Part of split specification. See `specifications-index.md` for full scope.

## 1. Overview

### 1.1 Purpose

本仕様は、ドキュメントサイトをビルドして公開する再利用可能ワークフローの振る舞いを定義します。
あわせて、本リポジトリの既存サイト公開ワークフローを、再利用可能ワークフローの呼び出しに置き換える際の振る舞いを定義します。

変更理由: ワークフロー定義は保護領域です。本変更の目的は、公開手順を複製せず各リポジトリで使えるようにすることです。

### 1.2 Scope

本仕様は、このワークフローの振る舞いの規則と分類の意味を定義します。

対象は、呼び出しの契約、ジョブの構成と順序、権限、実行環境の検証、既存サイトの継続、および非機能要件と制約です。
ビルドの手順と公開判定の内容は、分割した他の仕様が定めます。
実装の詳細は対象外です。

Every item in Sections 3–5 carries one `Class`:

| Class       | Meaning                                                                                    |
| ----------- | ------------------------------------------------------------------------------------------ |
| `Contract`  | External interface observable from outside the module. Changing it is a breaking change    |
| `Guarantee` | Property the implementation always upholds without appearing in the interface shape        |
| `Extension` | Future extension. Not implemented now; records only what the current design must not block |

### 1.3 Terminology

Terms follow `universal-dictionary.md`. Their definitions live only there.
This specification cites them by UD-ID and does not redefine them.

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

## 2. Design Principles

### 2.1 Classification Philosophy

- ビルドは、起動されたすべての実行で行います。公開は、公開条件 (UD-PUB-003) を満たす実行に限ります。
- 公開の権限は、公開するジョブだけが持ちます。
- 「公開しない」は正常な結果です。「公開できるか判断できない」は失敗です。
- 呼び出し元リポジトリ (UD-CAL-001) は、手順を複製せず、呼び出しと入力の指定だけで利用します。

### 2.2 Design Assumptions

- 呼び出し元リポジトリ (UD-CAL-001) は、ルートのパッケージ定義で pnpm のバージョンを指定しています。
- 呼び出しジョブ (UD-CAL-002) は、`contents: read`、`pages: write`、`id-token: write` を付与します。pull request を含むすべての実行で必要です。
- 呼び出し元の GitHub Pages の Source は「GitHub Actions」です。
- 呼び出し元の公開環境 `github-pages` は、`v*.*.*` タグからの公開を許可しています。

### 2.3 External Design Summary

#### Feature Decomposition

| Unit                       | Responsibility                                                     | REQ Coverage                               |
| -------------------------- | ------------------------------------------------------------------ | ------------------------------------------ |
| 再利用可能ワークフロー     | 呼び出しの受け付け、ジョブの順序と権限、実行環境の検証、結果の返却 | REQ-F-001, REQ-F-009, REQ-F-010, REQ-F-012 |
| 既存サイト公開ワークフロー | 既存のドキュメントサイト (UD-SITE-001) 向けの値を指定した呼び出し  | REQ-F-011                                  |
| ビルド処理                 | サイトのビルドと成果物の受け渡し                                   | Covered in: `specifications-build.md`      |
| 公開処理                   | 公開判定 (UD-PUB-004) と公開                                       | Covered in: `specifications-publish.md`    |

<!-- impl-note: 再利用可能ワークフローは ru-publish-docs.yml、置き換え対象は ci-publish-docs.yml。ビルド処理は ca-build-docs、公開処理は ca-publish-docs、公開判定は内部専用の _ca-check-publish。 -->

#### Unit Interaction Map

```text
+------------------+
|  Caller Job      |
+------------------+
        |
        v
+------------------------------------------------+
|  Reusable Workflow                             |
|  +----------------+        +----------------+  |
|  | Build Job      | -----> | Deploy Job     |  |
|  | build + judge  | judged | publish        |  |
|  +----------------+  true  +----------------+  |
+------------------------------------------------+
        |                            |
        v                            v
  [run result]                [GitHub Pages]
```

#### Data Flow Diagram

```text
[Inputs] --> [Validate Environment] --> [Build] --> [Publish Judgment]
                                           |               |
                                           |               +--> false --> [Success, no publish]
                                           |               |
                                           |               v true
                                           |        [Validate Environment] --> [Publish] --> [page_url]
                                           v
                                  [Failure, no publish]
```

### 2.4 Non-Goals

> **Derivation**: All items come from REQUIREMENTS "Out of Scope".

- pnpm 以外のパッケージマネージャーへの対応 ← REQ: Out of Scope #1
- GitHub Pages 以外のホスティングへの公開 ← REQ: Out of Scope #2

### 2.5 Behavioral Design Decisions

| ID    | Decision                                                                                             | Rationale                                                    | Affected Rules                | Status |
| ----- | ---------------------------------------------------------------------------------------------------- | ------------------------------------------------------------ | ----------------------------- | ------ |
| DD-01 | ワークフローを複製せず、再利用可能ワークフローを呼び出す                                             | 複製すると、アクションの更新時に全コピーの手修正が必要になる | R-001                         | Active |
| DD-02 | ビルドと公開を分け、公開の権限を公開するジョブに限る                                                 | 権限を最小限にする                                           | R-002, R-005〜R-009           | Active |
| DD-03 | 入力の既定値は、特定のサイトに依存しない汎用の値にする                                               | どのリポジトリでも使えるようにする                           | R-001                         | Active |
| DD-04 | 公開は、`main` に含まれるリリースタグ (UD-PUB-002) 付きのコミットに限る (push / `workflow_dispatch`) | リリースした版だけを公開する                                 | R-004, R-005, R-006           | Active |
| DD-05 | pnpm のバージョンは、ルートのパッケージ定義の指定から取得する                                        | 現在の動作を維持する                                         | — (`specifications-build.md`) | Active |

> **Note**: These derive from REQUIREMENTS Design Decisions.
> To promote one to a Decision Record, use `/deckrd dr --add`.

### 2.6 Related Decision Records

No Decision Records currently affect this specification.

### 2.7 DD to DR Promotion Criteria

> **Purpose**: When to promote a DD to a formal DR.
> Promotion is a **human judgment**; these criteria do not automate it.

**Consider promoting a DD when:**

1. Cross-specification Impact — The decision affects multiple specifications or modules
2. Architectural Significance — The decision constrains future design choices
3. Non-trivial Alternatives — Multiple viable options existed
4. Stakeholder Visibility Required — The decision should be reviewable by external parties

**Keep as DD when:**

- Decision is local to this specification only
- No significant alternatives existed
- Rationale is self-evident from context

> **Action**: To promote, run `/deckrd dr --add` with the DD context,
> then update DD Status to `Promoted → DR-xx`.

---

## 3. Behavioral Specification

### 3.1 Input Domain

| Item                                                                    | Class    | Description                                                                                                                                                                     |
| ----------------------------------------------------------------------- | -------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 呼び出し                                                                | Contract | 呼び出し元リポジトリ (UD-CAL-001) は、呼び出しジョブ (UD-CAL-002) の `uses:` で再利用可能ワークフローを起動する。起動方法は呼び出しだけとする                                   |
| 入力 `working-directory`、`build-script`、`output-path`、`node-version` | Contract | すべて省略できる。指定値はビルドにそのまま渡す。既定値と値の扱いは `specifications-build.md` が定める                                                                           |
| 呼び出し側の権限                                                        | Contract | 呼び出しジョブは `contents: read`、`pages: write`、`id-token: write` を付与する                                                                                                 |
| 公開環境の設定                                                          | Contract | `github-pages` 環境の deployment branch policy が `v*.*.*` タグからの公開を許可している。本リポジトリの現在の設定は `main` と `gh-pages` ブランチだけを許可するため、変更が必要 |
| 既存サイトのトリガー                                                    | Contract | 既存サイト公開ワークフローは、次のイベントで起動する: `main` への push、`main`・`master`・`releases` 向けの pull request、`workflow_dispatch`、`vX.Y.Z` タグの push             |
| 既存サイトの指定値                                                      | Contract | 既存サイト公開ワークフローは、`working-directory: aglabo.github.io` と `build-script: build:docs` を明示して呼び出す                                                            |

### 3.2 Output Semantics

| Item            | Class    | Description                                                                          |
| --------------- | -------- | ------------------------------------------------------------------------------------ |
| 出力 `page_url` | Contract | 公開した実行では、公開先の URL を呼び出し元に返す。公開しない実行では値を持たない    |
| 成功 (公開あり) | Contract | ビルドと公開の両方が成功した                                                         |
| 成功 (公開なし) | Contract | ビルドが成功し、公開条件 (UD-PUB-003) を満たさないため、公開するジョブをスキップした |
| 失敗            | Contract | 環境の検証、ビルド、公開判定 (UD-PUB-004)、公開のいずれかが失敗した                  |

### 3.3 Invariants and Constraints

| Item                     | Class     | Description                                                                                                                                                                                                                                  |
| ------------------------ | --------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 公開するジョブの権限     | Guarantee | `pages: write` と `id-token: write` だけを持ち、リポジトリをチェックアウトしない (この構成で動作することは未確認)                                                                                                                            |
| その他のジョブの権限     | Guarantee | `contents: read` だけを持つ。`pages: write` と `id-token: write` は持たない                                                                                                                                                                  |
| 環境の検証               | Guarantee | すべてのジョブは、ビルドまたは公開を始める前に実行環境を検証する                                                                                                                                                                             |
| 公開の直列化             | Guarantee | 公開するジョブは固定の concurrency グループに属し、実行中の公開を中断しない                                                                                                                                                                  |
| concurrency の分離       | Guarantee | 呼び出し側は、公開するジョブと同じ concurrency グループを使わない (デッドロックを避ける)                                                                                                                                                     |
| 既存サイトの concurrency | Guarantee | 既存サイト公開ワークフローは現在の指定を残し、pull request の古い実行だけを中断する                                                                                                                                                          |
| 手順の一元管理           | Guarantee | ビルドと公開の手順、および外部アクションのバージョンは、本リポジトリだけで管理する                                                                                                                                                           |
| 同一リポジトリの参照     | Guarantee | 再利用可能ワークフローは、同一リポジトリ内のアクションを `$/` で参照する。これにより `-pre` タグは不要になる。外部の呼び出し元から解決できることは未確認                                                                                     |
| 既存サイトの参照形式     | Guarantee | 既存サイト公開ワークフローは、再利用可能ワークフローを `$/` で参照する                                                                                                                                                                       |
| バージョンの固定         | Guarantee | ワークフローは完全なバージョンタグで参照し、コミット SHA をアクションのロックファイルに記録する。Composite Action は外部アクションをコミット SHA で固定し、タグをコメントで併記する。ロックファイルは `gh actions-lock` で生成する           |
| 静的検証                 | Guarantee | arbitre、ghalint、`gh actions-lock --verify` が成功する                                                                                                                                                                                      |
| テスト                   | Guarantee | Composite Action のテスト用ワークフローは、ビルド用と公開用の 2 つのアクションのテストを持つ。公開の実動作は pull request では確認できないため、公開側は静的な確認とし、実際の公開は初回リリースで既存サイト公開ワークフローを通して確認する |
| 使用例の記載             | Guarantee | README (英語版と日本語版) とリファレンスページは、使用例を記載する。使用例には呼び出し側の権限と公開環境の設定を含める                                                                                                                       |

<!-- impl-note: 環境の検証は ca-validate-environment を使う。ロックファイルは .github/workflows/actions.lock、テストは _tests_ca_composite-actions.yml に追加し summary に登録する。チェックアウトでは persist-credentials: false とし、後続ステップは outcome で連結する。入力値は式展開ではなく env 経由でスクリプトに渡す。 -->

---

## 4. Decision Rules

Evaluation MUST follow this order:

| Rule ID | Step | Class     | Condition                                                                                                      | Outcome                                                             |
| ------- | ---: | --------- | -------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------- |
| R-001   |    1 | Contract  | 呼び出し元がイベントを受けて再利用可能ワークフローを呼び出す (既存サイトは 3.1 のトリガーと指定値を使う)       | 指定された入力でビルドするジョブを起動する                          |
| R-002   |    2 | Contract  | 呼び出しジョブ (UD-CAL-002) が必要な権限を付与していない                                                       | ジョブは実行されず、実行は失敗する (プラットフォームの挙動。未確認) |
| R-003   |    3 | Contract  | ビルドするジョブで実行環境の検証が失敗する                                                                     | ビルドせずに失敗する。公開しない                                    |
| R-004   |    4 | Contract  | ビルド、または公開判定 (UD-PUB-004) が失敗する。対象コミット (UD-PUB-001) の履歴や `main` を読めない場合を含む | 公開するジョブをスキップし、ワークフローを失敗にする                |
| R-005   |    5 | Contract  | ビルドが成功し、公開条件 (UD-PUB-003) を満たさない                                                             | 公開するジョブをスキップし、成功で終了する                          |
| R-006   |    6 | Guarantee | ビルドが成功し、公開条件を満たすが、同じグループの公開が実行中である                                           | 実行中の公開を中断せず、完了を待つ                                  |
| R-007   |    7 | Contract  | 公開するジョブで実行環境の検証が失敗する                                                                       | 公開せずに失敗する                                                  |
| R-008   |    8 | Contract  | Pages アーティファクト (UD-SITE-002) の公開が失敗する                                                          | ワークフローを失敗にする                                            |
| R-009   |    9 | Contract  | 公開が成功する                                                                                                 | 成功で終了し、`page_url` を返す                                     |

No reordering is permitted.

---

## 5. Edge Cases

| Input                                        | Class     | Classification                                                                      | REQ       | Rationale                                              |
| -------------------------------------------- | --------- | ----------------------------------------------------------------------------------- | --------- | ------------------------------------------------------ |
| pull request での実行                        | Contract  | ビルドだけを実行し、公開するジョブをスキップする                                    | REQ-F-009 | 未マージの内容を公開しない。呼び出し側の権限指定は必要 |
| fork からの pull request                     | Contract  | ビルドの成功を期待する (権限指定がある状態での動作は未確認)                         | REQ-F-009 | プラットフォームは fork の実行の権限を制限する         |
| lockfile の不一致                            | Contract  | ビルドが失敗し、公開するジョブは実行されない                                        | REQ-F-012 | 失敗した成果物を公開しない                             |
| タグのない `main` への push (既存サイト)     | Contract  | ビルドだけを実行する                                                                | REQ-F-011 | 公開の時点は、リリースタグ (UD-PUB-002) の付与に変わる |
| `-pre` などの接尾辞を持つタグだけの push     | Contract  | ビルドが起動しても公開しない                                                        | REQ-F-011 | 接尾辞付きのタグはリリースタグではない                 |
| `main` とリリースタグを同時に push           | Guarantee | 2 つの実行がそれぞれ公開する場合がある。公開は直列化する                            | REQ-F-011 | 二重の公開は許容する                                   |
| 公開の待機中に、さらに新しい公開が要求される | Guarantee | 実行中の公開は中断しない。待機中の実行は新しい実行に置き換わる可能性がある (未確認) | REQ-F-011 | concurrency はプラットフォームの機能に従う             |

---

## 6. Requirements Traceability

| Requirement ID | Spec Rule                | Notes                                                            |
| -------------- | ------------------------ | ---------------------------------------------------------------- |
| REQ-F-001      | R-001, 3.1               | 呼び出しの契約                                                   |
| REQ-F-002      | —                        | Covered in: `specifications-build.md`                            |
| REQ-F-003      | —                        | Covered in: `specifications-build.md`                            |
| REQ-F-004      | —                        | Covered in: `specifications-build.md`                            |
| REQ-F-005      | —                        | Covered in: `specifications-build.md`                            |
| REQ-F-006      | —                        | Covered in: `specifications-publish.md`                          |
| REQ-F-007      | —                        | Covered in: `specifications-publish.md`                          |
| REQ-F-008      | —                        | Covered in: `specifications-publish.md`                          |
| REQ-F-009      | R-002, 3.3               | 呼び出される側のジョブに適用する。呼び出しジョブは権限を付与する |
| REQ-F-010      | R-003, R-007, 3.3        | 両ジョブで検証する                                               |
| REQ-F-011      | R-001, 3.1, Section 5    | 既存サイトの継続                                                 |
| REQ-F-012      | R-004                    | 失敗時は公開しない                                               |
| REQ-NF-001     | 3.3 手順の一元管理       |                                                                  |
| REQ-NF-002     | 3.3 テスト               |                                                                  |
| REQ-NF-003     | 3.3 使用例の記載         |                                                                  |
| REQ-C-001      | 3.3 バージョンの固定     |                                                                  |
| REQ-C-002      | 3.3 静的検証             |                                                                  |
| REQ-C-003      | 1.1                      | 変更理由を明記                                                   |
| REQ-C-004      | 3.3 同一リポジトリの参照 |                                                                  |
| REQ-C-005      | 3.1 公開環境の設定       | リポジトリ設定の変更が必要                                       |

---

## 7. Open Questions

> **Status**: COMPLETE (以下は実装前または初回リリースで確認する項目)

| # | Question                                                                                                                      | Source               | Impact                                                             |
| - | ----------------------------------------------------------------------------------------------------------------------------- | -------------------- | ------------------------------------------------------------------ |
| 1 | `$/` の参照は、外部の呼び出し元と ghalint で問題なく動くか (未確認)                                                           | REQ-C-004, REQ-C-002 | 外部リポジトリで利用できない、または静的検証が失敗する可能性がある |
| 2 | 公開するジョブは、チェックアウトと `contents: read` なしで、環境の検証と公開を実行できるか。private リポジトリを含む (未確認) | REQ-F-009, REQ-F-010 | 権限の構成を見直す可能性がある                                     |
| 3 | 呼び出しジョブに公開権限を指定した状態で、pull request (fork を含む) のビルドが成功するか (未確認)                            | REQ-F-009            | pull request での確認ができない可能性がある                        |
| 4 | ruleset が、現在のチェック名 `Build Docs` と `Deploy to GitHub Pages` を必須にしていないか (未確認)                           | REQ-F-011            | チェック名の変更でマージできなくなる可能性がある                   |

---

## 8. Change History

| Date       | Version | Description           |
| ---------- | ------- | --------------------- |
| 2026-12-29 | 1.0.0   | Initial specification |
