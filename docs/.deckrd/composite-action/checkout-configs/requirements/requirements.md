---
title: "Requirements: checkout-configs"
module: "composite-action/checkout-configs"
status: Draft
version: 1.0.2
created: "2026-12-12"
generated_by: "deckrd rev"
---

<!-- textlint-disable ja-technical-writing/sentence-length -->
<!-- textlint-disable ja-technical-writing/max-comma -->
<!-- markdownlint-disable no-duplicate-heading line-length -->

> **Normative Statement**
> This document defines binding requirements.
> Implementations MUST conform to this document.
> RFC 2119 keywords apply to this document only.

## 1. Overview

### 1.1 Purpose

CI の利用者が、設定リポジトリ (既定は `aglabo/global-configs`) の最新版と固定バージョンを、1 回の呼び出しで用意できるようにします。

Source: specifications.md#1.1 Purpose, `.github/actions/ca-checkout-configs/action.yml:11-16`

### 1.2 Scope

- 設定リポジトリの最新 (デフォルトブランチ) を `configs/global-configs` に置くこと。
- 同じリポジトリの固定バージョンのタグを `configs/security-configs` に置くこと。
- 2 つのチェックアウト結果を出力として返すこと。
- 不正なバージョンの指定を失敗として扱うこと。

**Out of Scope**: 認証トークンの指定、チェックアウト先パスの指定、外部リポジトリからの呼び出しの動作保証 [INFERRED]。

Source: specifications.md#2.4 Non-Goals

## 2. Context

- Target Environment: GitHub Actions の workflow (composite action として呼び出す)。
- Related Components: 内部アクション `_ca-checkout-repos`、設定リポジトリ `aglabo/global-configs`。
- Assumptions: 呼び出し側が `contents: read` の権限を持つ。利用者は CI workflow の作成者である [INFERRED]。

Source: specifications.md#2.2 Design Assumptions, `.github/actions/ca-checkout-configs/action.yml:16,42,51`

### System Context Diagram

```text
[CI workflow 作成者] --> +----------------------+ --> [aglabo/global-configs]
                         |   checkout-configs   |
[後続の step]        <-- +----------------------+ <-- [_ca-checkout-repos]
```

## 3. Design Decisions (Summary)

このモジュールに `decision-records.md` はありません。次の 2 件は仕様書の DD で、DR にはなっていません。

| ID    | Decision                                                       | Linked Record                      |
| ----- | -------------------------------------------------------------- | ---------------------------------- |
| DD-01 | 空のバージョンを「デフォルトブランチ (latest)」として扱う      | なし (specifications.md#2.5 DD-01) |
| DD-02 | 固定バージョン側ではバージョンを必須にし、暗黙の最新に戻さない | なし (specifications.md#2.5 DD-02) |

## 4. Functional Requirements

### REQ-F-001: 最新の設定を取得する

- EARS Type: Event-driven

```text
GIVEN 利用者がアクションを呼び出す
  WHEN 呼び出しが始まる
THEN the system SHALL 設定リポジトリのデフォルトブランチを configs/global-configs に置く.
```

**Rationale**: 利用者は、常に最新の共通設定を参照したいためです [INFERRED]。

Source: specifications.md#R-002, `.github/actions/ca-checkout-configs/action.yml:39-46`

**Acceptance Criteria**:

| AC ID  | Scenario                         |
| ------ | -------------------------------- |
| AC-001 | 入力なしで最新の設定が取得される |

### REQ-F-002: 固定バージョンの設定を取得する

- EARS Type: Event-driven

```text
GIVEN 利用者がアクションを呼び出す
  WHEN 呼び出しが始まる
THEN the system SHALL 指定バージョンのタグを configs/security-configs に置く.
```

**Rationale**: 利用者は、セキュリティ設定を再現できる固定バージョンで使いたいためです [INFERRED]。

Source: specifications.md#R-003, `.github/actions/ca-checkout-configs/action.yml:48-56`

**Acceptance Criteria**:

| AC ID  | Scenario                                     |
| ------ | -------------------------------------------- |
| AC-002 | 既定のバージョンで固定バージョンが取得される |

### REQ-F-003: 入力に既定値を持つ

- EARS Type: Feature-based

```text
GIVEN 利用者が入力を省略する
  WHERE repo と security-configs-version に既定値がある
THEN the system SHALL repo に aglabo/global-configs を、security-configs-version に v0.0.2 を使う.
```

**Rationale**: 利用者が引数なしで呼び出せるようにするためです [INFERRED]。

Source: specifications.md#3.1 Input Domain, `.github/actions/ca-checkout-configs/action.yml:18-26`

**Acceptance Criteria**:

| AC ID  | Scenario                                     |
| ------ | -------------------------------------------- |
| AC-001 | 入力なしで最新の設定が取得される             |
| AC-002 | 既定のバージョンで固定バージョンが取得される |

### REQ-F-004: 不正なバージョンを拒否する

- EARS Type: Unwanted behavior

```text
GIVEN 利用者が security-configs-version を指定する
  NOT DO バージョンが v<X>.<Y>.<Z> でない、または存在しないタグのまま取得を続ける
THEN the system SHALL アクションを失敗させる.
```

**Rationale**: 誤ったバージョンで古い設定や別の設定を使うことを防ぐためです [INFERRED]。

Source: specifications.md#R-004, `.github/actions/_ca-checkout-repos/action.yml:41-49,57-78`

**Acceptance Criteria**:

| AC ID  | Scenario                                     |
| ------ | -------------------------------------------- |
| AC-003 | 形式が不正なバージョンでアクションが失敗する |
| AC-004 | 存在しないタグでアクションが失敗する         |

### REQ-F-005: チェックアウトの結果を返す

- EARS Type: Event-driven

```text
GIVEN 2 つのチェックアウトが成功した
  WHEN アクションが終了する
THEN the system SHALL 取得したリポジトリ、バージョン、置き場所を示す 2 つの出力を返す.
```

**Rationale**: 後続の step が、何をどこに取得したかを確認できるようにするためです [INFERRED]。

Source: specifications.md#R-006, `.github/actions/ca-checkout-configs/action.yml:28-34`

**Acceptance Criteria**:

| AC ID  | Scenario                                    |
| ------ | ------------------------------------------- |
| AC-005 | 成功時に 2 つの出力が期待どおりの内容になる |

## 5. Non-Functional Requirements

### REQ-NF-001: 最小の権限

アクションは `contents: read` の権限だけで動作しなければなりません (MUST) [INFERRED]。

Source: specifications.md#3.1 Input Domain, `.github/actions/ca-checkout-configs/action.yml:16`

### REQ-NF-002: 認証情報を残さない

チェックアウトは、認証情報を作業ディレクトリに残してはなりません (MUST NOT) [INFERRED]。

Source: specifications.md#R-005, `.github/actions/_ca-checkout-repos/action.yml:57-65`

### REQ-NF-003: 軽量な取得

チェックアウトは、履歴を浅く (深さ 1) 取得するべきです (SHOULD) [INFERRED]。

Source: specifications.md#R-005, `.github/actions/_ca-checkout-repos/action.yml:64`

## 6. Constraints

### REQ-C-001: 取得先パスは固定

最新は `configs/global-configs` に、固定バージョンは `configs/security-configs` に置きます。利用者はパスを変更できません。

Source: specifications.md#3.2 Output Semantics, `.github/actions/ca-checkout-configs/action.yml:46,56`

## 7. User Stories

| Story ID | Role               | Goal                                  | Reason                               | Related Requirements |
| -------- | ------------------ | ------------------------------------- | ------------------------------------ | -------------------- |
| US-001   | CI workflow 作成者 | 最新の設定を 1 回の呼び出しで用意する | 共通設定を毎回手で取得したくない     | REQ-F-001, REQ-F-003 |
| US-002   | CI workflow 作成者 | 固定バージョンの設定を用意する        | 結果を再現できる状態で検査したい     | REQ-F-002, REQ-F-004 |
| US-003   | CI workflow 作成者 | 取得結果を後続の step で確認する      | 何を取得したかをログや判定に使いたい | REQ-F-005            |

役割と目的は、入力にステークホルダーの記述がないため `[INFERRED]` です。

## 8. Acceptance Criteria

```gherkin
# AC-001: 入力なしで最新の設定が取得される
# Requirement: REQ-F-001, REQ-F-003
Scenario: 入力なしで最新の設定が取得される
  Given 入力を何も指定しない
  When  アクションを呼び出す
  Then  configs/global-configs にデフォルトブランチの内容が置かれる

# AC-002: 既定のバージョンで固定バージョンが取得される
# Requirement: REQ-F-002, REQ-F-003
Scenario: 既定のバージョンで固定バージョンが取得される
  Given 入力を何も指定しない
  When  アクションを呼び出す
  Then  configs/security-configs に v0.0.2 の内容が置かれる

# AC-003: 形式が不正なバージョンでアクションが失敗する
# Requirement: REQ-F-004
Scenario: 形式が不正なバージョンでアクションが失敗する
  Given security-configs-version に not-a-version を指定する
  When  アクションを呼び出す
  Then  アクションは失敗する

# AC-004: 存在しないタグでアクションが失敗する
# Requirement: REQ-F-004
Scenario: 存在しないタグでアクションが失敗する
  Given security-configs-version に v999.999.999 を指定する
  When  アクションを呼び出す
  Then  アクションは失敗する

# AC-005: 成功時に 2 つの出力が期待どおりの内容になる
# Requirement: REQ-F-005
Scenario: 成功時に 2 つの出力が期待どおりの内容になる
  Given 入力を何も指定しない
  When  アクションが成功する
  Then  global-configs 出力は "aglabo/global-configs@latest / configs/global-configs" になる
  And   security-configs 出力は "aglabo/global-configs@v0.0.2 / configs/security-configs" になる
```

Source: implementation.md#Phase 4 Commit 2, Commit 3, `.github/actions/_ca-checkout-repos/action.yml:91-93`

## 9. Open Questions

| Question                                                               | Type          | Impact Area         | Owner |
| ---------------------------------------------------------------------- | ------------- | ------------------- | ----- |
| 利用者とステークホルダーの定義がない。役割は推定である                 | Stakeholder   | 7. User Stories     | 未定  |
| 外部リポジトリから呼んだとき、アクションが同じ版で動くか未検証         | Scope         | 1.2 Scope           | 未定  |
| バージョン形式とリポジトリ形式の厳密な規則を、この文書は定義していない | Specification | REQ-F-004           | 未定  |
| 最新を「デフォルトブランチ」とする決定に DR がない                     | Decision      | 3. Design Decisions | 未定  |
| `contents: read` だけで動く根拠が、テスト job の権限設定しかない       | Evidence      | REQ-NF-001          | 未定  |
| 失敗時に出力がどうなるかは、標準動作からの推定である                   | Behavior      | REQ-F-005           | 未定  |

Source: specifications.md#7 Open Questions

## 10. Traceability

| REQ ID     | AC IDs         | Type           |
| ---------- | -------------- | -------------- |
| REQ-F-001  | AC-001         | Functional     |
| REQ-F-002  | AC-002         | Functional     |
| REQ-F-003  | AC-001, AC-002 | Functional     |
| REQ-F-004  | AC-003, AC-004 | Functional     |
| REQ-F-005  | AC-005         | Functional     |
| REQ-NF-001 | N/A            | Non-Functional |
| REQ-NF-002 | N/A            | Non-Functional |
| REQ-NF-003 | N/A            | Non-Functional |
| REQ-C-001  | N/A            | Constraint     |

仕様書との対応は次のとおりです。

| REQ ID     | specifications.md                   |
| ---------- | ----------------------------------- |
| REQ-F-001  | R-002                               |
| REQ-F-002  | R-003                               |
| REQ-F-003  | 3.1 Input Domain, Edge 5 (入力なし) |
| REQ-F-004  | R-004, Edge 5                       |
| REQ-F-005  | R-006                               |
| REQ-NF-001 | 3.1 Input Domain                    |
| REQ-NF-002 | R-005                               |
| REQ-NF-003 | R-005                               |
| REQ-C-001  | 3.2 Output Semantics                |

## 11. Change History

| Date       | Version | Description                                                                                |
| ---------- | ------- | ------------------------------------------------------------------------------------------ |
| 2026-12-12 | 1.0.0   | Reverse engineered by /deckrd rev                                                          |
| 2026-12-29 | 1.0.1   | Correct the default security-configs tag to v0.0.2                                         |
| 2026-12-29 | 1.0.2   | Recompute source line citations; close the non-default repo open question (verified by CI) |
