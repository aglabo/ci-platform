---
title: "Design Specification: Publish Docs Build"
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

本仕様は、ドキュメントサイト (UD-SITE-001) をビルドする単位の振る舞いを定めます。
この単位は、ビルド結果を Pages アーティファクト (UD-SITE-002) として受け渡します。

### 1.2 Scope

本仕様は、ビルドの単位の振る舞いの規則と分類の意味を定義します。

実装の詳細は対象外です。

対象は REQ-F-002、REQ-F-003、REQ-F-004、REQ-F-005 です。公開の処理とワークフローのジョブ構成は対象外です。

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
| UD-SITE-001 | ドキュメントサイト     |
| UD-SITE-002 | Pages アーティファクト |

---

## 2. Design Principles

### 2.1 Classification Philosophy

- ビルドの結果は、成功か失敗のどちらかです。
- 成功した場合だけ、Pages アーティファクト (UD-SITE-002) を受け渡します。
- サイトごとの違いは入力で指定します。ビルドの単位は、特定のサイトに依存しません。
- 依存関係は、呼び出し元リポジトリ (UD-CAL-001) の lockfile に固定された内容を使います。

### 2.2 Design Assumptions

- 呼び出し元リポジトリ (UD-CAL-001) は、ビルドの単位が始まる前にチェックアウトされています。
- ルートの `package.json` の `packageManager` が、pnpm のバージョンを指定しています。
- ビルドの単位は、リポジトリのチェックアウトと実行環境の検証を担いません。
- ビルドの単位は、公開の権限を必要としません。

### 2.3 External Design Summary

#### Feature Decomposition

| Unit    | Responsibility                               | REQ Coverage         |
| ------- | -------------------------------------------- | -------------------- |
| Inputs  | 入力の既定値の適用と、出力先の指定の検査     | REQ-F-002            |
| Prepare | pnpm と Node.js の準備、pnpm store の再利用  | REQ-F-003, REQ-F-004 |
| Install | lockfile を固定した依存関係のインストール    | REQ-F-003, REQ-F-005 |
| Build   | ビルドスクリプトの実行と、ビルド結果の受渡し | REQ-F-003            |

#### Unit Interaction Map

```text
+----------+     +----------+     +----------+     +----------+
|  Inputs  | --> | Prepare  | --> | Install  | --> |  Build   |
+----------+     +----------+     +----------+     +----------+
```

各単位は左から順に実行します。失敗した単位より後は実行しません。

#### Data Flow Diagram

```text
[Inputs] --> [Apply Defaults] --> [Prepare Tools] --> [Frozen Install] --> [Run Script] --> [Pages Artifact]
                   |                                         |                  |
                   v                                         v                  v
          [Validate Output Path]                          [Failure]          [Failure]
                   |
                   v
               [Failure]
```

### 2.4 Non-Goals

- pnpm 以外のパッケージマネージャーへの対応 ← REQ: Out of Scope #1
- GitHub Pages 以外のホスティングへの対応 ← REQ: Out of Scope #2

### 2.5 Behavioral Design Decisions

| ID    | Decision                                                  | Rationale                                        | Affected Rules | Status |
| ----- | --------------------------------------------------------- | ------------------------------------------------ | -------------- | ------ |
| DD-02 | ビルドと公開を別の単位に分ける                            | 公開の権限を公開側のジョブに限るため             | R-008          | Active |
| DD-03 | 入力の既定値を、特定のサイトに依存しない汎用の値にする    | どのリポジトリでも同じ単位を使えるようにするため | R-001          | Active |
| DD-05 | pnpm のバージョンを、ルートの `packageManager` から決める | 現在の動作を維持するため                         | R-003          | Active |

> **Note**: These derive from REQUIREMENTS Design Decisions.
> To promote one to a Decision Record, use `/deckrd dr --add`.

**Status Values:**

- `Active` — Currently in effect within this specification
- `Promoted → DR-xx` — Elevated to formal Decision Record (see Section 2.6)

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

<!-- impl-note: unit = composite action `ca-build-docs`. Inputs: `working-directory`, `build-script`, `output-path`, `node-version`, `artifact-name`. Runs synchronously as job steps; success = all steps succeed, failure = step failure. No declared outputs. -->
<!-- impl-note: artifact upload uses `actions/upload-pages-artifact`; install uses `pnpm install --frozen-lockfile`. Copy the pnpm / setup-node steps from `ca-setup-repo`. Pin external actions by commit SHA with a tag comment (REQ-C-001). -->

### 3.1 Input Domain

| Item                           | Class     | Description                                                                                                                            |
| ------------------------------ | --------- | -------------------------------------------------------------------------------------------------------------------------------------- |
| `working-directory`            | Contract  | ドキュメントサイト (UD-SITE-001) のディレクトリ。既定値は `.`                                                                          |
| `build-script`                 | Contract  | 実行する pnpm スクリプトの名前。既定値は `build`                                                                                       |
| `output-path`                  | Contract  | ビルド結果の出力先。`working-directory` からの相対パス。絶対パスと、親ディレクトリを指す `..` を含む値は受け付けない。既定値は `build` |
| `node-version`                 | Contract  | Node.js のバージョン。既定値は `24`                                                                                                    |
| `artifact-name`                | Contract  | Pages アーティファクト (UD-SITE-002) の名前。既定値は `github-pages`                                                                   |
| ルートの `package.json`        | Contract  | 呼び出し元リポジトリ (UD-CAL-001) のルートにあり、`packageManager` で pnpm のバージョンを指定する                                      |
| lockfile                       | Contract  | `working-directory` でのインストールで pnpm が見つける lockfile。workspace のルートにあってもよい                                      |
| チェックアウト済みのリポジトリ | Guarantee | 呼び出し元リポジトリ (UD-CAL-001) は、ビルドの開始前にチェックアウトされていることを前提とする                                         |

### 3.2 Output Semantics

| Item                   | Class     | Description                                                                                                       |
| ---------------------- | --------- | ----------------------------------------------------------------------------------------------------------------- |
| 成功                   | Contract  | `output-path` の内容を、`artifact-name` の名前の Pages アーティファクト (UD-SITE-002) として受け渡す              |
| 失敗                   | Contract  | ビルドの単位を失敗にする。原因は、不正な入力、lockfile の不一致、スクリプトの失敗、出力の欠落などである           |
| 失敗時の成果物         | Guarantee | 失敗した場合、後続の処理を実行せず、Pages アーティファクト (UD-SITE-002) をアップロードしない                     |
| lockfile の不変性      | Guarantee | インストールを続行するために lockfile を更新しない                                                                |
| 入力値の扱い           | Guarantee | 入力値はデータとしてスクリプトに渡し、スクリプトの本文には展開しない                                              |
| パッケージマネージャー | Extension | pnpm 以外への対応は将来の変更とする。現在の設計は、パッケージマネージャーに依存する処理をビルドの単位の内側に保つ |

---

## 4. Decision Rules

Evaluation MUST follow this order:

| Rule ID | Step | Class     | Condition                                                                                                                    | Outcome                                                                                                                                   |
| ------- | ---: | --------- | ---------------------------------------------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------- |
| R-001   |    1 | Contract  | 入力が省略されている                                                                                                         | その入力の既定値を使う。指定されていれば指定値を使う                                                                                      |
| R-002   |    2 | Contract  | 入力が空文字列である、`output-path` か `working-directory` が絶対パスか `..` を含む、または `working-directory` が存在しない | インストールの前に失敗する                                                                                                                |
| R-003   |    3 | Contract  | 入力の検査を通過した                                                                                                         | ルートの `packageManager` が指定する pnpm と、`node-version` の Node.js を準備する                                                        |
| R-004   |    4 | Guarantee | pnpm の準備が完了した                                                                                                        | pnpm store のキャッシュを利用する。キーはリポジトリ内のすべての `pnpm-lock.yaml` から決める。キャッシュがあってもインストールは省略しない |
| R-005   |    5 | Contract  | lockfile が `package.json` と一致しない                                                                                      | `working-directory` でのインストールが失敗し、ビルドを実行しない                                                                          |
| R-006   |    6 | Contract  | インストールに成功し、`build-script` の実行が失敗した                                                                        | 失敗する                                                                                                                                  |
| R-007   |    7 | Contract  | スクリプトに成功したが、`output-path` がないか、空である                                                                     | 失敗する                                                                                                                                  |
| R-008   |    8 | Contract  | 上記のいずれの失敗にも該当しない                                                                                             | `output-path` の内容をアップロードし、成功する                                                                                            |
| R-009   |    — | Extension | pnpm 以外のパッケージマネージャーに対応する場合                                                                              | 現在は実装しない。パッケージマネージャーに依存する処理を、この単位の外に広げない                                                          |

No reordering is permitted.

---

## 5. Edge Cases

| Input                                                                    | Class     | Classification                                        | REQ       | Rationale                                            |
| ------------------------------------------------------------------------ | --------- | ----------------------------------------------------- | --------- | ---------------------------------------------------- |
| すべての入力を省略                                                       | Contract  | ルートで `build` を実行し、`build` の内容を受け渡す   | REQ-F-002 | 汎用の既定値を適用する                               |
| `output-path` が絶対パス                                                 | Contract  | 失敗                                                  | REQ-F-002 | 出力先は `working-directory` からの相対指定に限る    |
| `output-path` が `..` を含む                                             | Contract  | 失敗                                                  | REQ-F-002 | `working-directory` の外を指す指定を受け付けない     |
| `working-directory` が絶対パス、`..` を含む、または存在しない            | Contract  | 失敗                                                  | REQ-F-002 | チェックアウトしたリポジトリ内のディレクトリに限る   |
| 入力に空文字列を指定                                                     | Contract  | 失敗                                                  | REQ-F-002 | 省略とは区別し、既定値に置き換えない                 |
| lockfile が workspace のルートにある                                     | Contract  | その lockfile を使ってインストールする                | REQ-F-005 | lockfile の探索は pnpm に従う                        |
| `working-directory` の `package.json` が別の `packageManager` を指定する | Contract  | バージョンの解決にはルートの指定を使う (動作は未検証) | REQ-F-004 | サイト側の指定はバージョンの解決に使わない           |
| lockfile が `package.json` と一致しない                                  | Contract  | 失敗                                                  | REQ-F-005 | 固定した依存関係でビルドする                         |
| スクリプトは成功したが出力がないか、出力先が空                           | Contract  | 失敗                                                  | REQ-F-003 | 受け渡すビルド結果がない                             |
| pnpm store のキャッシュがない                                            | Guarantee | インストールを実行し、ビルドを続行する                | REQ-F-003 | キャッシュは再利用の手段であり、ビルドの条件ではない |

---

## 6. Requirements Traceability

| Requirement ID | Spec Rule                  | Notes                                    |
| -------------- | -------------------------- | ---------------------------------------- |
| REQ-F-001      | —                          | Covered in: `specifications-workflow.md` |
| REQ-F-002      | R-001, R-002               | 入力と既定値                             |
| REQ-F-003      | R-003, R-004, R-006〜R-008 | 準備、キャッシュ、ビルド、アップロード   |
| REQ-F-004      | R-003                      | ルートの `packageManager`                |
| REQ-F-005      | R-005                      | AC-004 のうち、ビルドの失敗              |
| REQ-F-006      | —                          | Covered in: `specifications-publish.md`  |
| REQ-F-007      | —                          | Covered in: `specifications-publish.md`  |
| REQ-F-008      | —                          | Covered in: `specifications-publish.md`  |
| REQ-F-009      | —                          | Covered in: `specifications-workflow.md` |
| REQ-F-010      | —                          | Covered in: `specifications-workflow.md` |
| REQ-F-011      | —                          | Covered in: `specifications-workflow.md` |
| REQ-F-012      | —                          | Covered in: `specifications-workflow.md` |

---

## 7. Open Questions

> **Status**: COMPLETE

| # | Question                                                                                                       | Source     | Impact                               |
| - | -------------------------------------------------------------------------------------------------------------- | ---------- | ------------------------------------ |
| 1 | pnpm が `working-directory` の `packageManager` に従ってバージョンを切り替えないか (未検証)                    | REQ-F-004  | ルートの指定が使われない可能性がある |
| 2 | ルートに `package.json` または `packageManager` がない場合の扱いをどう定めるか。準備の手順が失敗するかは未検証 | REQ-F-004  | エラーの契約が未確定                 |
| 3 | lockfile がない場合に、インストールが失敗するか (未検証)                                                       | REQ-F-005  | エッジケースが未確定                 |
| 4 | テストでビルドの単位を同じ実行内で複数回使う場合、`artifact-name` を分ければ名前の衝突を避けられるか (未検証)  | REQ-NF-002 | テスト構成に影響する                 |

---

## 8. Change History

| Date       | Version | Description           |
| ---------- | ------- | --------------------- |
| 2026-12-29 | 1.0.0   | Initial specification |
