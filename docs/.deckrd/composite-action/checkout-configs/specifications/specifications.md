---
title: "Design Specification: checkout-configs"
based-on: implementation/implementation.md v1.0.0 ([INFERRED] requirements.md は存在しない)
status: Draft
version: 1.2.0
created: "2026-12-12"
module: "composite-action/checkout-configs"
generated_by: "deckrd rev"
---

<!-- textlint-disable ja-technical-writing/sentence-length -->
<!-- textlint-disable ja-technical-writing/max-comma -->
<!-- markdownlint-disable no-duplicate-heading line-length -->

## 1. Overview

### 1.1 Purpose

公開 composite action `checkout-configs` (`ca-checkout-configs`) の振る舞いを定義します。
アクションは設定リポジトリを 2 回チェックアウトします。最新 (デフォルトブランチ) を `configs/global-configs` に、固定バージョンのタグを `configs/security-configs` に置きます。

Source: implementation.md#1.1 Purpose, `.github/actions/ca-checkout-configs/action.yml:11-16`

### 1.2 Scope

この仕様は `checkout-configs` の振る舞いの規則と分類の意味を定義します。実装の詳細は対象外です。

Sections 3〜5 の各項目は、次の `Class` を 1 つ持ちます。

| Class       | Meaning                                                                    |
| ----------- | -------------------------------------------------------------------------- |
| `Contract`  | モジュールの外から観測できるインターフェース。変更は破壊的変更になる       |
| `Guarantee` | インターフェースの形には現れないが、実装が常に守る性質                     |
| `Extension` | 将来の拡張。現在は実装せず、現在の設計が妨げてはならないことだけを記録する |

`requirements.md` と `universal-dictionary.md` はこのモジュールにない。そのため、用語節 (Terminology) と `dictionary` を置かない。REQ との対応は `[INFERRED]` とする。

---

## 2. Design Principles

### 2.1 Classification Philosophy

外部から観測できるもの (入力名、既定値、出力の形式、失敗の有無、チェックアウト先) を `Contract` とする。
内部アクションが担う性質 (浅いチェックアウト、認証情報を残さない) を `Guarantee` とする。
検証されていない呼び出し方は `Extension` とする。

### 2.2 Design Assumptions

- 実際のチェックアウトと入力の検証は、内部アクション `_ca-checkout-repos` に委譲される。本仕様は、呼び出し側が約束する結果だけを扱う。
  Source: implementation.md#1.2 Reference, `.github/actions/_ca-checkout-repos/action.yml:41-94`
- アクションは `contents: read` の権限だけで動く。
  Source: `.github/actions/ca-checkout-configs/action.yml:16`, implementation.md#Open Questions

### 2.3 External Design Summary

#### Feature Decomposition

| Unit             | Responsibility                                       | REQ Coverage        |
| ---------------- | ---------------------------------------------------- | ------------------- |
| latest checkout  | デフォルトブランチを `configs/global-configs` に置く | [INFERRED] REQ なし |
| pinned checkout  | 指定タグを `configs/security-configs` に置く         | [INFERRED] REQ なし |
| result reporting | 2 つの結果を出力として返す                           | [INFERRED] REQ なし |

#### Unit Interaction Map

```text
+-----------------+     +-----------------+
| latest checkout | --> | pinned checkout |
+-----------------+     +-----------------+
         |                       |
         v                       v
+-----------------+     +-----------------+
| output:         |     | output:         |
| global-configs  |     | security-configs|
+-----------------+     +-----------------+
```

2 つのチェックアウトは、この順に実行される。

Source: `.github/actions/ca-checkout-configs/action.yml:40-56`

#### Data Flow Diagram

```text
[repo, security-configs-version] --> [latest checkout] --> [pinned checkout] --> [2 outputs]
                                                                 |
                                                                 v
                                                  [version validation: fail before checkout]
```

### 2.4 Non-Goals

requirements.md がないため、Out of Scope の元はない。コードとテストから、次を対象外とする。

- 認証トークンの指定 (`token` は渡さない)。 [INFERRED]
  Source: `.github/actions/ca-checkout-configs/action.yml:43-46,52-56`, implementation.md#Phase 2
- チェックアウト先パスの指定 (パスは固定)。
  Source: `.github/actions/ca-checkout-configs/action.yml:46,56`, implementation.md#Open Questions

### 2.5 Behavioral Design Decisions

| ID    | Decision                                                          | Rationale                                                       | Affected Rules | Status |
| ----- | ----------------------------------------------------------------- | --------------------------------------------------------------- | -------------- | ------ |
| DD-01 | 空のバージョンを「デフォルトブランチ (latest)」として扱う         | [INFERRED] コードのコメントだけが根拠で、DR はない              | R-002          | Active |
| DD-02 | `security-configs` ではバージョンを必須にし、フォールバックしない | 固定バージョンの指定漏れを、暗黙の最新で隠さないため [INFERRED] | R-003, R-005   | Active |

Source: `.github/actions/ca-checkout-configs/action.yml:39,48,54-55`

### 2.6 Related Decision Records

このモジュールに Decision Record はまだない。

### 2.7 DD to DR Promotion Criteria

DD-01 は、デフォルトブランチを意味する規約を決めるため、DR への昇格を検討する価値がある。昇格の判断は人が行う。昇格するときは `/deckrd dr --add` を使う。

---

## 3. Behavioral Specification

### 3.1 Input Domain

| Item                       | Class     | Description                                                                                 |
| -------------------------- | --------- | ------------------------------------------------------------------------------------------- |
| `repo`                     | Contract  | 任意。`owner/repo` 形式。既定値は `aglabo/global-configs`。2 つのチェックアウトの両方で使う |
| `security-configs-version` | Contract  | 任意。`v<X>.<Y>.<Z>` 形式のタグ。既定値は `v0.0.2`                                          |
| 入力の数                   | Contract  | 入力は上の 2 つだけ。パスやトークンの入力はない                                             |
| 権限                       | Guarantee | `contents: read` だけで動く                                                                 |

Source: `.github/actions/ca-checkout-configs/action.yml:18-26`, implementation.md#Phase 1

### 3.2 Output Semantics

| Item                         | Class     | Description                                                                  |
| ---------------------------- | --------- | ---------------------------------------------------------------------------- |
| `global-configs` 出力        | Contract  | `<repo>@latest / configs/global-configs` 形式の文字列                        |
| `security-configs` 出力      | Contract  | `<repo>@<version> / configs/security-configs` 形式の文字列                   |
| `configs/global-configs`     | Contract  | デフォルトブランチの内容が置かれる                                           |
| `configs/security-configs`   | Contract  | 指定タグの内容が置かれる                                                     |
| チェックアウトの性質         | Guarantee | 浅い (深さ 1) チェックアウトで、認証情報をワークツリーに残さない             |
| 外部リポジトリからの呼び出し | Extension | `$/` が呼び出し側と同じ ref に解決される前提を、現在の設計は妨げない。未検証 |

Source: `.github/actions/ca-checkout-configs/action.yml:28-34`, `.github/actions/_ca-checkout-repos/action.yml:57-94`, implementation.md#Phase 4

---

## 4. Decision Rules

Evaluation MUST follow this order:

| Rule ID | Step | Class     | Condition                                                                       | Outcome                                                                                                                                                            |
| ------- | ---: | --------- | ------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| R-001   |    1 | Contract  | アクションを呼ぶ                                                                | `global-configs`、`security-configs` の順に 2 回のチェックアウトを行う                                                                                             |
| R-002   |    2 | Contract  | latest のチェックアウト                                                         | `repo` のデフォルトブランチを `configs/global-configs` に置く。バージョンは不要。呼び出し元自身でも default branch                                                 |
| R-003   |    3 | Contract  | pinned のチェックアウト                                                         | `repo` の `security-configs-version` のタグを `configs/security-configs` に置く。バージョンは必須。タグは `refs/tags/<version>` で指定し、同名のブランチは使わない |
| R-004   |    4 | Contract  | `security-configs-version` が空、または `v<X>.<Y>.<Z>` でない、またはタグがない | アクションは失敗する。不正な入力はチェックアウトの前に拒否される。タグがないときはタグと `repo` を表示する                                                         |
| R-005   |    5 | Guarantee | どのチェックアウトでも                                                          | 浅く取得し、認証情報を残さず、トークンを渡さない                                                                                                                   |
| R-006   |    6 | Contract  | チェックアウトが成功する                                                        | 結果を `<repo>@<tag> / <path>` として出力する。空バージョンの `<tag>` は `latest`                                                                                  |
| R-007   |    — | Extension | 外部リポジトリから `@<ref>` で呼ぶ                                              | 評価しない。`$/` が同じ ref に解決されるかは未検証                                                                                                                 |

No reordering is permitted.

Source:

- R-001: `.github/actions/ca-checkout-configs/action.yml:40-56`, implementation.md#Phase 2
- R-002: `.github/actions/ca-checkout-configs/action.yml:39-46`, implementation.md#Phase 2 Commit 1
- R-003: `.github/actions/ca-checkout-configs/action.yml:48-56`, `.github/actions/_ca-checkout-repos/action.yml:62`, implementation.md#Phase 2 Commit 2
- R-004: `.github/actions/_ca-checkout-repos/action.yml:41-49,57-78`, `.github/actions/_ca-checkout-repos/scripts/validate-inputs.sh:39-44`, implementation.md#Phase 4 Commit 3
- R-005: `.github/actions/_ca-checkout-repos/action.yml:57-65`
- R-006: `.github/actions/_ca-checkout-repos/action.yml:83-94`, `.github/actions/ca-checkout-configs/action.yml:29-34`
- R-007: implementation.md#Open Questions

---

## 5. Edge Cases

| Input                                                 | Class     | Classification                                   | REQ        | Rationale                                                                        |
| ----------------------------------------------------- | --------- | ------------------------------------------------ | ---------- | -------------------------------------------------------------------------------- |
| 入力なし                                              | Contract  | 既定の `repo` と `v0.0.2` で成功する             | [INFERRED] | 両方の入力に既定値があるため (R-002, R-003)                                      |
| `security-configs-version: not-a-version`             | Contract  | 失敗する                                         | [INFERRED] | 形式が `v<X>.<Y>.<Z>` ではないため (R-004)                                       |
| `security-configs-version: v999.999.999` (存在しない) | Contract  | 失敗する                                         | [INFERRED] | タグが存在しないため (R-004)                                                     |
| `security-configs-version: ""` (空)                   | Contract  | 失敗する                                         | [INFERRED] | `security-configs` はバージョンが必須で、フォールバックしないため (R-003, R-004) |
| `repo` を既定値以外にする                             | Contract  | 渡された `repo` から両方を取得する               | [INFERRED] | `inputs.repo` が渡され、テスト job が `actions/checkout` で確認する (R-001)      |
| チェックアウトの成功時の出力                          | Guarantee | どちらの出力にも、`<repo>@<tag> / <path>` が入る | [INFERRED] | R-006                                                                            |

Source: implementation.md#Phase 4 Commit 2, Commit 3, `.github/actions/ca-checkout-configs/action.yml:20-26,54-55`

---

## 6. Requirements Traceability

requirements.md が存在しないため、すべての REQ との対応は `[INFERRED]` です。

| Requirement ID | Spec Rule | Notes                                           |
| -------------- | --------- | ----------------------------------------------- |
| [INFERRED]     | R-001     | 2 回のチェックアウト。implementation.md#Phase 2 |
| [INFERRED]     | R-002     | latest。implementation.md#Phase 2               |
| [INFERRED]     | R-003     | pinned。implementation.md#Phase 2               |
| [INFERRED]     | R-004     | 不正バージョン。implementation.md#Phase 4       |
| [INFERRED]     | R-005     | 浅い取得。implementation.md#1.2 Reference       |
| [INFERRED]     | R-006     | 出力。implementation.md#Phase 1 Commit 3        |
| [INFERRED]     | Edge 5    | 既定値と不正入力                                |

---

## 7. Open Questions

> **Status**: INCOMPLETE

| # | Question                                                                                                                     | Source                                                 | Impact                               |
| - | ---------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------ | ------------------------------------ |
| 1 | バージョン形式 (`v<X>.<Y>.<Z>`) とリポジトリ形式の詳細な規則は `_ca-validate-config-inputs` にあり、この仕様では読んでいない | `validate-inputs.sh:18,42`                             | R-004 の条件の厳密さ                 |
| 2 | 存在しないタグで失敗するのが、チェックアウトの前か途中かは、システムテストの結果でしか分からない                             | implementation.md#Phase 4 Commit 3                     | R-004 の「チェックアウトの前」の範囲 |
| 3 | 失敗後に `security-configs` の出力がどうなるかは、GitHub Actions の標準動作から推定した [INFERRED]                           | `.github/actions/ca-checkout-configs/action.yml:32-34` | R-006                                |
| 4 | `$/` が外部リポジトリからの呼び出しで同じ ref に解決されるか                                                                 | implementation.md#Open Questions                       | R-007                                |
| 5 | `latest` を「デフォルトブランチ」とする決定に DR がない                                                                      | implementation.md#Open Questions                       | DD-01                                |
| 6 | `contents: read` だけで動く根拠は、テスト job の `permissions` だけである                                                    | implementation.md#Open Questions                       | 3.1 の権限                           |
| 7 | 入力名が Issue #256 の案 (`version`, `path`) から変わった経緯が不明                                                          | implementation.md#Open Questions                       | 3.1 の入力                           |

---

## 8. Change History

| Date       | Version | Description                                                                                                                                      |
| ---------- | ------- | ------------------------------------------------------------------------------------------------------------------------------------------------ |
| 2026-12-12 | 1.0.0   | Reverse engineered by /deckrd rev                                                                                                                |
| 2026-12-29 | 1.1.0   | own repository: latest resolves to its default branch; checkout-error message; default security-configs tag v0.0.2                               |
| 2026-12-29 | 1.2.0   | Recompute source line citations; close the non-default repo and test_scope open questions; a given version is checked out as refs/tags/<version> |
