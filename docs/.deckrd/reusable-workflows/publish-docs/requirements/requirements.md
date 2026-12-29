---
title: "Requirements: Publish Docs"
module: "reusable-workflows/publish-docs"
status: Draft
version: 1.2.0
created: "2026-12-29"
---

> **Normative Statement**
> This document defines binding requirements.
> Implementations MUST conform to this document.
> RFC 2119 keywords apply to this document only.

## 1. Overview

### 1.1 Purpose

各ツールリポジトリが、数行の `uses:` でドキュメントサイトをビルドし、GitHub Pages へ公開できるようにします (issue #132)。
現在の `ci-publish-docs.yml` は `aglabo.github.io` 専用で、他のリポジトリで使うにはワークフロー全体の複製と編集が必要です。

### 1.2 Scope

- ビルド用 Composite Action (`ca-build-docs`、仮称)
- 公開用 Composite Action (`ca-publish-docs`、仮称)
- 再利用可能ワークフロー (`ru-publish-docs.yml`、仮称)
- `ci-publish-docs.yml` を再利用可能ワークフローの呼び出しに置き換える変更
- `actions.lock` の更新
- `_tests_ca_composite-actions.yml` へのテスト追加
- `README.md`、`README.ja.md`、`aglabo.github.io/docs/reference/` への使用例の追加

**Out of Scope**: pnpm 以外のパッケージマネージャー、GitHub Pages 以外のホスティング。

## 2. Context

- Target Environment: GitHub Actions
- Related Components:
  - `.github/workflows/ci-publish-docs.yml`
  - `.github/actions/ca-setup-repo`
  - `.github/actions/ca-validate-environment`
  - `.github/workflows/ru-qa-*.yml`
  - `.github/workflows/actions.lock`
- Assumptions:
  - 呼び出し元リポジトリは、ルートの `package.json` の `packageManager` で pnpm のバージョンを指定している。
  - 呼び出し元リポジトリは、呼び出しジョブに `pages: write` と `id-token: write` を付与する。
  - 呼び出し元リポジトリの GitHub Pages の Source は「GitHub Actions」に設定されている。

### System Context Diagram

```text
                              +--------------------------------+
[Caller Repository] --uses--> | ru-publish-docs                |
                              |  +--------------------------+  |
                              |  | build : ca-build-docs    |  |
                              |  +--------------------------+  |
                              |               |                |
                              |               v                |
                              |  +--------------------------+  | --> [GitHub Pages]
[Caller Repository] <-------- |  | deploy: ca-publish-docs  |  |
                    result    |  +--------------------------+  | <-- [GitHub Pages]
                              +--------------------------------+     page_url
```

## 3. Design Decisions (Summary)

| No. | Decision                                                                      | Linked Record |
| --- | ----------------------------------------------------------------------------- | ------------- |
| 1   | ワークフローの複製をやめ、再利用可能ワークフローを呼び出す                    | -             |
| 2   | ビルドと公開を別の Composite Action に分け、公開の権限を deploy ジョブに限る  | -             |
| 3   | 入力の既定値は、特定のサイトに依存しない汎用の値にする                        | -             |
| 4   | 公開は、`main` 上のコミットを指す `vX.Y.Z` タグの実行に限る                   | -             |
| 5   | pnpm のバージョンは、ルートの `package.json` の `packageManager` から取得する | -             |

ワークフローの複製を続ける案は、アクションのバージョン更新時に全コピーを手で直す必要があるため、不採用です。

## 4. Functional Requirements

### REQ-F-001: Reusable Workflow Invocation

- EARS Type: Event-driven

```text
GIVEN 呼び出し元リポジトリが pnpm でドキュメントサイトを管理している
  WHEN 呼び出し元が再利用可能ワークフローを `uses:` で呼び出す
THEN the system SHALL build ジョブと deploy ジョブでサイトのビルドと公開を行う (公開条件は REQ-F-007)。
```

**Rationale**: ワークフローの複製なしで利用できるようにします。ワークフローは `workflow_call` で起動し、build ジョブはビルド用アクションを、deploy ジョブは公開用アクションを使います。

**Acceptance Criteria**:

| AC ID  | Scenario                                   |
| ------ | ------------------------------------------ |
| AC-001 | バージョンタグの push でビルドして公開する |

### REQ-F-002: Configurable Inputs

- EARS Type: Feature/config-based

```text
GIVEN 呼び出し元が再利用可能ワークフローを呼び出す
  WHERE 入力 `working-directory`、`build-script`、`output-path`、`node-version` を指定または省略する
THEN the system SHALL 指定値を使い、省略された入力には既定値を使う。
```

| Input               | Default | Meaning                                     |
| ------------------- | ------- | ------------------------------------------- |
| `working-directory` | `.`     | ドキュメントサイトのディレクトリ            |
| `build-script`      | `build` | 実行する pnpm スクリプト                    |
| `output-path`       | `build` | 出力先 (`working-directory` からの相対パス) |
| `node-version`      | `24`    | Node.js のバージョン                        |

ビルド用 Composite Action の入力も、すべて明示的な既定値を持たなければなりません (MUST)。

**Rationale**: リポジトリごとに異なる構成をサポートします。

**Acceptance Criteria**:

| AC ID  | Scenario                                   |
| ------ | ------------------------------------------ |
| AC-001 | バージョンタグの push でビルドして公開する |
| AC-003 | `aglabo.github.io` を引き続き公開する      |

### REQ-F-003: Site Build

- EARS Type: Event-driven

```text
GIVEN 呼び出し元リポジトリがチェックアウトされている
  WHEN build ジョブがビルド用アクションを実行する
THEN the system SHALL pnpm と Node.js の準備、pnpm store のキャッシュ、
     `pnpm install --frozen-lockfile`、ビルドスクリプトの実行、
     `actions/upload-pages-artifact` による出力のアップロードを行う。
```

**Rationale**: 現在のビルド手順を 1 つのアクションにまとめます。pnpm と Node.js の準備手順は `ca-setup-repo` に合わせます。

**Acceptance Criteria**:

| AC ID  | Scenario                                   |
| ------ | ------------------------------------------ |
| AC-001 | バージョンタグの push でビルドして公開する |

### REQ-F-004: pnpm Version Resolution

- EARS Type: Event-driven

```text
GIVEN ルートの `package.json` に `packageManager` が指定されている
  WHEN ビルド用アクションが pnpm を準備する
THEN the system SHALL `packageManager` が指定するバージョンの pnpm を使う。
```

**Rationale**: 現在の動作を維持します。`working-directory` 内の `package.json` は、バージョンの解決に使いません。

**Acceptance Criteria**:

| AC ID  | Scenario                                   |
| ------ | ------------------------------------------ |
| AC-001 | バージョンタグの push でビルドして公開する |

### REQ-F-005: Frozen Lockfile

- EARS Type: Unwanted behavior

```text
GIVEN ビルド用アクションが依存関係をインストールする
  NOT DO lockfile を更新してインストールを続行する
THEN the system SHALL lockfile が `package.json` と一致しない場合にジョブを失敗させる。
```

**Rationale**: 現在のワークフローと同じく、lockfile に固定した依存関係でビルドします。

**Acceptance Criteria**:

| AC ID  | Scenario                            |
| ------ | ----------------------------------- |
| AC-004 | lockfile の不一致でビルドが失敗する |

### REQ-F-006: Site Publication

- EARS Type: Event-driven

```text
GIVEN build ジョブが Pages アーティファクトをアップロードしている
  WHEN deploy ジョブが公開用アクションを実行する
THEN the system SHALL `actions/deploy-pages` で GitHub Pages に公開し、
     公開先の URL を出力 `page_url` として返す。
```

**Rationale**: 公開処理を再利用できる単位にします。

**Acceptance Criteria**:

| AC ID  | Scenario                                   |
| ------ | ------------------------------------------ |
| AC-001 | バージョンタグの push でビルドして公開する |

### REQ-F-007: Deploy Condition

- EARS Type: Event-driven

```text
GIVEN build ジョブが成功している
  WHEN 実行が `vX.Y.Z` 形式のタグの ref で起動され、対象コミットが `main` に含まれ、
       イベントが push または `workflow_dispatch` である
THEN the system SHALL deploy ジョブを実行する。
```

**Rationale**: リリースした版だけを公開します。`-pre` タグは対象外です。
対象コミットは実行時の `github.sha` とし、そのコミットが `main` の祖先 (`main` の先端を含む) かどうかで「`main` に含まれる」を判定します。
手動実行で公開する場合は、リリースタグを指定します。`main` への push は、コミットにタグがあっても、ビルドだけを実行します。

**Acceptance Criteria**:

| AC ID  | Scenario                                            |
| ------ | --------------------------------------------------- |
| AC-001 | バージョンタグの push でビルドして公開する          |
| AC-005 | `main` に含まれないコミットの手動実行では公開しない |
| AC-006 | タグのない `main` への push では公開しない          |

### REQ-F-008: Deploy Prevention

- EARS Type: Unwanted behavior

```text
GIVEN ワークフローが実行されている
  NOT DO REQ-F-007 の条件を満たさない実行 (pull request を含む) でサイトを公開する
THEN the system SHALL deploy ジョブをスキップし、ビルドだけを実行する。
```

**Rationale**: 未マージの内容を公開しないようにします。

**Acceptance Criteria**:

| AC ID  | Scenario                                            |
| ------ | --------------------------------------------------- |
| AC-002 | pull request ではビルドだけを実行する               |
| AC-005 | `main` に含まれないコミットの手動実行では公開しない |
| AC-006 | タグのない `main` への push では公開しない          |

### REQ-F-009: Least Privilege

- EARS Type: Unwanted behavior

```text
GIVEN 再利用可能ワークフローがジョブを定義する
  NOT DO deploy 以外のジョブに `pages: write` または `id-token: write` を付与する
THEN the system SHALL `pages: write` と `id-token: write` を deploy ジョブだけに設定し、
     他のジョブの権限を `contents: read` にする。
```

**Rationale**: `actions/deploy-pages` は OIDC トークンを必要とするため、権限を必要なジョブに限ります。

**Acceptance Criteria**:

| AC ID  | Scenario                              |
| ------ | ------------------------------------- |
| AC-002 | pull request ではビルドだけを実行する |

### REQ-F-010: Environment Validation

- EARS Type: Event-driven

```text
GIVEN 再利用可能ワークフローのジョブが開始している
  WHEN ビルドまたは公開の処理を始める前
THEN the system SHALL `ca-validate-environment` で実行環境を検証する。
```

**Rationale**: 現在のワークフローと既存の再利用可能ワークフローの方式に合わせます。

**Acceptance Criteria**:

| AC ID  | Scenario                                   |
| ------ | ------------------------------------------ |
| AC-001 | バージョンタグの push でビルドして公開する |

### REQ-F-011: Existing Site Continuity

- EARS Type: Event-driven

```text
GIVEN `ci-publish-docs.yml` が再利用可能ワークフローの呼び出しに置き換えられている
  WHEN 置き換え前のトリガー、または `vX.Y.Z` タグの push が発生する
THEN the system SHALL `working-directory: aglabo.github.io` と `build-script: build:docs` を
     明示的に指定してサイトをビルドし、REQ-F-007 の条件で公開する。
```

**Rationale**: 既存サイトのビルドと公開先を維持します。公開の時点は、`main` への push からバージョンタグの付与に変わります。

**Acceptance Criteria**:

| AC ID  | Scenario                              |
| ------ | ------------------------------------- |
| AC-003 | `aglabo.github.io` を引き続き公開する |

### REQ-F-012: Failed Build

- EARS Type: Unwanted behavior

```text
GIVEN build ジョブが失敗している
  NOT DO deploy ジョブを実行する
THEN the system SHALL 公開をスキップし、ワークフローを失敗にする。
```

**Rationale**: 現在のジョブの依存関係を維持します。

**Acceptance Criteria**:

| AC ID  | Scenario                            |
| ------ | ----------------------------------- |
| AC-004 | lockfile の不一致でビルドが失敗する |

## 5. Non-Functional Requirements

### REQ-NF-001: Maintainability

ビルドと公開の手順とアクションのバージョンは、本リポジトリで一元管理できなければなりません (MUST)。
呼び出し元は、手順を複製せずに利用できなければなりません (MUST)。

### REQ-NF-002: Testability

`_tests_ca_composite-actions.yml` は、2 つの Composite Action のテストを持たなければなりません (MUST)。

### REQ-NF-003: Documentation

`README.md`、`README.ja.md`、リファレンスページは、使用例を記載しなければなりません (MUST)。

## 6. Constraints

### REQ-C-001: Version Pinning

- ワークフローは完全なバージョンタグで参照し、コミット SHA を `actions.lock` に記録しなければなりません (MUST)。
- Composite Action は、外部アクションをコミット SHA で固定し、タグをコメントで併記しなければなりません (MUST)。
- `actions.lock` は `gh actions-lock` で生成しなければなりません (MUST)。

### REQ-C-002: Static Verification

arbitre、ghalint、`gh actions-lock --verify` が成功しなければなりません (MUST)。

### REQ-C-003: Protected Area

`.github/workflows/*.yml` は保護領域のため、変更理由を明記しなければなりません (MUST)。
本変更の理由は、公開手順を複製せずに各リポジトリで使えるようにすることです。

### REQ-C-004: Self-Reference

`ru-publish-docs.yml` は、同一リポジトリ内のアクションを `$/` で参照しなければなりません (MUST)。
新しいアクションは既存のリリースタグに含まれないため、`$/` の参照により `-pre` タグを不要にします。

### REQ-C-005: Pages Environment

`github-pages` 環境の deployment branch policy は、`v*.*.*` タグからの公開を許可しなければなりません (MUST)。
現在の設定は、`gh-pages` ブランチと `v*.*.*` タグを許可しています。

## 7. User Stories

| Story ID | Role                         | Goal                                                  | Reason                                         | Related Requirements            |
| -------- | ---------------------------- | ----------------------------------------------------- | ---------------------------------------------- | ------------------------------- |
| US-001   | ツールリポジトリの保守者     | As a 保守者, I want 数行の `uses:` でサイトを公開する | Because ワークフローの複製と手修正をなくしたい | REQ-F-001, REQ-F-003, REQ-F-006 |
| US-002   | ツールリポジトリの保守者     | As a 保守者, I want 構成を入力で指定する              | Because サイトの構成はリポジトリごとに異なる   | REQ-F-002, REQ-F-004            |
| US-003   | ドキュメントの貢献者         | As a 貢献者, I want pull request でビルドを確認する   | Because 公開前に失敗を見つけたい               | REQ-F-005, REQ-F-008, REQ-F-012 |
| US-004   | セキュリティを確認する担当者 | As a 担当者, I want 公開権限を deploy ジョブに限る    | Because 権限を最小限にしたい                   | REQ-F-009, REQ-F-010            |
| US-005   | ci-platform の保守者         | As a 保守者, I want 既存サイトの公開を維持する        | Because 置き換えで公開を止めたくない           | REQ-F-007, REQ-F-011            |

## 8. Acceptance Criteria

```gherkin
# AC-001: バージョンタグの push でビルドして公開する
# Requirement: REQ-F-001, 002, 003, 004, 006, 007, 010
Scenario: バージョンタグの push でビルドして公開する
  Given 呼び出し元が再利用可能ワークフローを呼び出し、必要な権限を付与している
  When  main 上のコミットに付けた vX.Y.Z タグを push する
  Then  指定した構成でサイトがビルドされ、GitHub Pages に公開され、page_url が得られる

# AC-002: pull request ではビルドだけを実行する
# Requirement: REQ-F-008, 009
Scenario: pull request ではビルドだけを実行する
  Given 呼び出し元が再利用可能ワークフローを呼び出している
  When  pull request でワークフローが実行される
  Then  build ジョブは contents: read の権限で実行され、deploy ジョブはスキップされる

# AC-003: aglabo.github.io を引き続き公開する
# Requirement: REQ-F-002, 011
Scenario: aglabo.github.io を引き続き公開する
  Given ci-publish-docs.yml が再利用可能ワークフローを呼び出している
  When  main 上のコミットに付けた vX.Y.Z タグを push する
  Then  aglabo.github.io が build:docs でビルドされ、公開される

# AC-004: lockfile の不一致でビルドが失敗する
# Requirement: REQ-F-005, 012
Scenario: lockfile の不一致でビルドが失敗する
  Given pnpm-lock.yaml が package.json と一致しない
  When  ワークフローが実行される
  Then  build ジョブが失敗し、公開されない

# AC-005: main に含まれないコミットの手動実行では公開しない
# Requirement: REQ-F-007, 008
Scenario: main に含まれないコミットの手動実行では公開しない
  Given 対象コミットが main に含まれない
  When  workflow_dispatch でワークフローを実行する
  Then  ビルドは実行され、deploy ジョブはスキップされる

# AC-006: タグのない main への push では公開しない
# Requirement: REQ-F-007, 008
Scenario: タグのない main への push では公開しない
  Given 対象コミットに vX.Y.Z タグがない
  When  main に push する
  Then  ビルドは実行され、deploy ジョブはスキップされる
```

## 9. Open Questions

| Question                                                                                                                                                                                                 | Type          | Impact Area          | Owner |
| -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------- | -------------------- | ----- |
| アクション名とワークフロー名 (`ca-build-docs`、`ca-publish-docs`、`ru-publish-docs.yml`) を確定するか                                                                                                    | Naming        | 全体                 | TBD   |
| `$/` の参照が、外部の呼び出し元と ghalint で問題なく動くか                                                                                                                                               | Verification  | REQ-C-004            | TBD   |
| 再利用可能ワークフローの呼び出しでは、呼び出しジョブ (`ci-publish-docs.yml` を含む) に公開権限の付与が必要となる。「権限は deploy ジョブだけ」の条件を、呼び出される側のジョブに適用すると解釈してよいか | Contradiction | REQ-F-009            | TBD   |
| 呼び出しジョブに公開権限を指定した状態で、pull request (fork からを含む) のビルドが成功するか                                                                                                            | Verification  | REQ-F-008            | TBD   |
| deploy ジョブに `contents: read` が必要か (現在の deploy ジョブは指定せずにチェックアウトしている。private リポジトリでの動作は未確認)                                                                   | Permissions   | REQ-F-009, REQ-F-010 | TBD   |
| 再利用可能ワークフローは `page_url` を `workflow_call` の出力として公開するか                                                                                                                            | Design        | REQ-F-006            | TBD   |
| concurrency を呼び出し元と呼び出される側のどちらに置くか (同じグループ式を両方に置くとデッドロックする可能性がある)                                                                                      | Design        | REQ-F-011            | TBD   |
| ジョブのチェック名が変わるため、ruleset が現在の `Build Docs` と `Deploy to GitHub Pages` を必須にしていないか                                                                                           | Verification  | REQ-F-011            | TBD   |
| 公開用アクションは pull request で公開まで実行できない。どの範囲をテストで確認するか                                                                                                                     | Testing       | REQ-NF-002           | TBD   |
| テストでビルド用アクションを複数回実行する場合、Pages アーティファクト名の衝突をどう避けるか                                                                                                             | Testing       | REQ-NF-002           | TBD   |
| `working-directory` を基準にした install、lockfile の探索、`output-path` の扱いをどう定めるか (monorepo の workspace を含む)                                                                             | Design        | REQ-F-002, REQ-F-003 | TBD   |

## 10. Traceability

| REQ ID     | AC IDs                 | Type           |
| ---------- | ---------------------- | -------------- |
| REQ-F-001  | AC-001                 | Functional     |
| REQ-F-002  | AC-001, AC-003         | Functional     |
| REQ-F-003  | AC-001                 | Functional     |
| REQ-F-004  | AC-001                 | Functional     |
| REQ-F-005  | AC-004                 | Functional     |
| REQ-F-006  | AC-001                 | Functional     |
| REQ-F-007  | AC-001, AC-005, AC-006 | Functional     |
| REQ-F-008  | AC-002, AC-005, AC-006 | Functional     |
| REQ-F-009  | AC-002                 | Functional     |
| REQ-F-010  | AC-001                 | Functional     |
| REQ-F-011  | AC-003                 | Functional     |
| REQ-F-012  | AC-004                 | Functional     |
| REQ-NF-001 | N/A                    | Non-Functional |
| REQ-NF-002 | N/A                    | Non-Functional |
| REQ-NF-003 | N/A                    | Non-Functional |
| REQ-C-001  | N/A                    | Constraint     |
| REQ-C-002  | N/A                    | Constraint     |
| REQ-C-003  | N/A                    | Constraint     |
| REQ-C-004  | N/A                    | Constraint     |
| REQ-C-005  | N/A                    | Constraint     |

## 11. Change History

| Date       | Version | Description                                     |
| ---------- | ------- | ----------------------------------------------- |
| 2026-12-29 | 1.0.0   | Initial release                                 |
| 2026-12-29 | 1.1.0   | AC-005: 判定を ref からコミットに変更           |
| 2026-12-30 | 1.2.0   | 公開する実行をタグの ref に限定、環境設定を更新 |
