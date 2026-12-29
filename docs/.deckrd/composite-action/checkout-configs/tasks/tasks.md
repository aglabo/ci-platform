---
title: "Implementation Tasks"
module: "composite-action/checkout-configs"
version: 1.0.1
status: Draft
created: "2026-12-12 00:00:00"
source: ".github/actions/ca-checkout-configs (code and tests)"
generated_by: "deckrd rev"
---

<!-- cspell:words CGC -->
<!-- textlint-disable ja-technical-writing/sentence-length -->
<!-- textlint-disable ja-technical-writing/max-comma -->
<!-- markdownlint-disable no-duplicate-heading line-length -->

> `.github/actions/ca-checkout-configs` のコードとテストから逆生成した tasks 文書である (`/deckrd rev --to tasks`)。
> 各タスクは 1 つのテストケース (`It` ブロック、または Actions の検証 step) に対応する。コードを正とする。

## Conventions

- Task ID (`T-XX-YY-ZZ`) は本書内の作業単位の ID とする。`Test ID` は、テストコードのケース名に埋め込まれた ID (`T-CGC-...`) を指す。
- ShellSpec の静的テストは `.github/actions/ca-checkout-configs/scripts/__tests__/unit/action.unit.spec.sh` (以下 `spec.sh`) にある。
- システムテストは `.github/workflows/_tests_ca_composite-actions.yml` (以下 `workflow.yml`) の `test-checkout-configs` job にある。
- 引数なしで呼ぶと、アクションは `aglabo/global-configs` を 2 回チェックアウトする。
  最新 (デフォルトブランチ) を `configs/global-configs` に、`v0.0.2` を `configs/security-configs` に置く。
- チェックアウトの実体は内部アクション `_ca-checkout-repos` が担う。本書はその振る舞いを範囲外とし、呼び出し側の配線だけを扱う。

---

## Task Summary

| Test Target                        | Scenarios | Cases | Status  |
| ---------------------------------- | --------- | ----- | ------- |
| T-01: action.yml の静的チェック    | 8         | 30    | done    |
| T-02: 不正バージョンの扱い (静的)  | 1         | 4     | done    |
| T-03: テスト job の静的チェック    | 1         | 6     | done    |
| T-04: Actions 上のシステムテスト   | 2         | 6     | done    |
| T-05: どのテストも覆っていない項目 | 1         | 2     | pending |

---

## T-01: action.yml の静的チェック

### [Normal] Normal Cases

#### T-01-01: メタデータ

- [x] **T-01-01-01**: name は `checkout-configs` である
  - Test ID: T-CGC-ACTCGC-01
  - Target: `action.yml` の `name`
  - Scenario: Given action.yml を静的に読む, When トップレベルの `name` を読む
  - Expected: Then `checkout-configs` に等しい
  - Source: `.github/actions/ca-checkout-configs/action.yml:11`, `.github/actions/ca-checkout-configs/scripts/__tests__/unit/action.unit.spec.sh:256`

- [x] **T-01-01-02**: `runs.using` は `composite` である
  - Test ID: T-CGC-ACTCGC-02
  - Target: `action.yml` の `runs.using`
  - Scenario: Given action.yml を静的に読む, When `runs.using` を読む
  - Expected: Then `composite` に等しい
  - Source: `.github/actions/ca-checkout-configs/action.yml:36-37`, `.github/actions/ca-checkout-configs/scripts/__tests__/unit/action.unit.spec.sh:261`

#### T-01-02: inputs

- [x] **T-01-02-01**: inputs は `repo` と `security-configs-version` の 2 つである
  - Test ID: T-CGC-ACTCGC-03
  - Target: `action.yml` の `inputs`
  - Scenario: Given action.yml を静的に読む, When inputs の子キーを並べる
  - Expected: Then `repo` と `security-configs-version` だけである
  - Source: `.github/actions/ca-checkout-configs/action.yml:18-26`, `.github/actions/ca-checkout-configs/scripts/__tests__/unit/action.unit.spec.sh:268`

- [x] **T-01-02-02**: `repo` の default の生テキストは `"aglabo/global-configs"` である
  - Test ID: T-CGC-ACTCGC-28
  - Target: `inputs.repo.default`
  - Scenario: Given action.yml を静的に読む, When `repo` の default を読む
  - Expected: Then 引用符つきで `"aglabo/global-configs"` に等しい
  - Source: `.github/actions/ca-checkout-configs/action.yml:22`, `.github/actions/ca-checkout-configs/scripts/__tests__/unit/action.unit.spec.sh:273`

- [x] **T-01-02-03**: `repo` は `required: false` である
  - Test ID: T-CGC-ACTCGC-30
  - Target: `inputs.repo.required`
  - Scenario: Given action.yml を静的に読む, When `repo` の required を読む
  - Expected: Then `false` に等しい
  - Source: `.github/actions/ca-checkout-configs/action.yml:21`, `.github/actions/ca-checkout-configs/scripts/__tests__/unit/action.unit.spec.sh:278`

- [x] **T-01-02-04**: `repo` は空でない description を持つ
  - Test ID: T-CGC-ACTCGC-29
  - Target: `inputs.repo.description`
  - Scenario: Given action.yml を静的に読む, When `repo` の description を読む
  - Expected: Then 空でない
  - Source: `.github/actions/ca-checkout-configs/action.yml:20`, `.github/actions/ca-checkout-configs/scripts/__tests__/unit/action.unit.spec.sh:283`

- [x] **T-01-02-05**: `security-configs-version` は `required: false` である
  - Test ID: T-CGC-ACTCGC-04
  - Target: `inputs.security-configs-version.required`
  - Scenario: Given action.yml を静的に読む, When required を読む
  - Expected: Then `false` に等しい
  - Source: `.github/actions/ca-checkout-configs/action.yml:25`, `.github/actions/ca-checkout-configs/scripts/__tests__/unit/action.unit.spec.sh:288`

- [x] **T-01-02-06**: `security-configs-version` の default の生テキストは `"v0.0.2"` である
  - Test ID: T-CGC-ACTCGC-05
  - Target: `inputs.security-configs-version.default`
  - Scenario: Given action.yml を静的に読む, When default を読む
  - Expected: Then 引用符つきで `"v0.0.2"` に等しい
  - Source: `.github/actions/ca-checkout-configs/action.yml:26`, `.github/actions/ca-checkout-configs/scripts/__tests__/unit/action.unit.spec.sh:293`

- [x] **T-01-02-07**: `security-configs-version` は空でない description を持つ
  - Test ID: T-CGC-ACTCGC-06
  - Target: `inputs.security-configs-version.description`
  - Scenario: Given action.yml を静的に読む, When description を読む
  - Expected: Then 空でない
  - Source: `.github/actions/ca-checkout-configs/action.yml:24`, `.github/actions/ca-checkout-configs/scripts/__tests__/unit/action.unit.spec.sh:298`

#### T-01-03: outputs

- [x] **T-01-03-01**: outputs は `global-configs` と `security-configs` である
  - Test ID: T-CGC-ACTCGC-07
  - Target: `action.yml` の `outputs`
  - Scenario: Given action.yml を静的に読む, When outputs の子キーを並べる
  - Expected: Then `global-configs` と `security-configs` だけである
  - Source: `.github/actions/ca-checkout-configs/action.yml:28-34`, `.github/actions/ca-checkout-configs/scripts/__tests__/unit/action.unit.spec.sh:305`

- [x] **T-01-03-02**: `global-configs` の value は step `global-configs` の `checked-out` である
  - Test ID: T-CGC-ACTCGC-08
  - Target: `outputs.global-configs.value`
  - Scenario: Given action.yml を静的に読む, When value を読む
  - Expected: Then `${{ steps.global-configs.outputs.checked-out }}` に等しい
  - Source: `.github/actions/ca-checkout-configs/action.yml:31`, `.github/actions/ca-checkout-configs/scripts/__tests__/unit/action.unit.spec.sh:310`

- [x] **T-01-03-03**: `security-configs` の value は step `security-configs` の `checked-out` である
  - Test ID: T-CGC-ACTCGC-09
  - Target: `outputs.security-configs.value`
  - Scenario: Given action.yml を静的に読む, When value を読む
  - Expected: Then `${{ steps.security-configs.outputs.checked-out }}` に等しい
  - Source: `.github/actions/ca-checkout-configs/action.yml:34`, `.github/actions/ca-checkout-configs/scripts/__tests__/unit/action.unit.spec.sh:315`

#### T-01-04: steps と呼び出し

- [x] **T-01-04-01**: steps の name はファイル順に `global-configs`, `security-configs` である
  - Test ID: T-CGC-ACTCGC-10
  - Target: `runs.steps`
  - Scenario: Given action.yml を静的に読む, When step 名を順に並べる
  - Expected: Then `global-configs security-configs` に等しい
  - Source: `.github/actions/ca-checkout-configs/action.yml:40,49`, `.github/actions/ca-checkout-configs/scripts/__tests__/unit/action.unit.spec.sh:322`

- [x] **T-01-04-02**: `uses:` を持つ step は 2 つとも該当する
  - Test ID: T-CGC-ACTCGC-11
  - Target: `runs.steps[*].uses`
  - Scenario: Given action.yml を静的に読む, When `uses:` を持つ step を並べる
  - Expected: Then 両方の step である
  - Source: `.github/actions/ca-checkout-configs/action.yml:42,51`, `.github/actions/ca-checkout-configs/scripts/__tests__/unit/action.unit.spec.sh:327`

- [x] **T-01-04-03**: step `global-configs` の uses は `$/.github/actions/_ca-checkout-repos` である
  - Test ID: T-CGC-ACTCGC-12
  - Target: step `global-configs` の `uses`
  - Scenario: Given action.yml を静的に読む, When uses を読む
  - Expected: Then `$/.github/actions/_ca-checkout-repos` に等しい
  - Source: `.github/actions/ca-checkout-configs/action.yml:42`, `.github/actions/ca-checkout-configs/scripts/__tests__/unit/action.unit.spec.sh:332`

- [x] **T-01-04-04**: step `security-configs` の uses は `$/.github/actions/_ca-checkout-repos` である
  - Test ID: T-CGC-ACTCGC-13
  - Target: step `security-configs` の `uses`
  - Scenario: Given action.yml を静的に読む, When uses を読む
  - Expected: Then `$/.github/actions/_ca-checkout-repos` に等しい
  - Source: `.github/actions/ca-checkout-configs/action.yml:51`, `.github/actions/ca-checkout-configs/scripts/__tests__/unit/action.unit.spec.sh:337`

#### T-01-05: step `global-configs` (latest) の with

- [x] **T-01-05-01**: `with.repo` は `${{ inputs.repo }}` である
  - Test ID: T-CGC-ACTCGC-14
  - Target: step `global-configs` の `with.repo`
  - Scenario: Given action.yml を静的に読む, When with.repo を読む
  - Expected: Then `${{ inputs.repo }}` に等しい
  - Source: `.github/actions/ca-checkout-configs/action.yml:44`, `.github/actions/ca-checkout-configs/scripts/__tests__/unit/action.unit.spec.sh:344`

- [x] **T-01-05-02**: `with.version` は空文字 `""` である (デフォルトブランチ)
  - Test ID: T-CGC-ACTCGC-15
  - Target: step `global-configs` の `with.version`
  - Scenario: Given action.yml を静的に読む, When with.version を読む
  - Expected: Then `""` に等しい
  - Source: `.github/actions/ca-checkout-configs/action.yml:45`, `.github/actions/ca-checkout-configs/scripts/__tests__/unit/action.unit.spec.sh:349`

- [x] **T-01-05-03**: `with.path` は `configs/global-configs` である
  - Test ID: T-CGC-ACTCGC-16
  - Target: step `global-configs` の `with.path`
  - Scenario: Given action.yml を静的に読む, When with.path を読む
  - Expected: Then `configs/global-configs` に等しい
  - Source: `.github/actions/ca-checkout-configs/action.yml:46`, `.github/actions/ca-checkout-configs/scripts/__tests__/unit/action.unit.spec.sh:354`

- [x] **T-01-05-04**: `with.version-required` を持たない (version は任意)
  - Test ID: T-CGC-ACTCGC-17
  - Target: step `global-configs` の `with.version-required`
  - Scenario: Given action.yml を静的に読む, When with.version-required を読む
  - Expected: Then 値は空である
  - Source: `.github/actions/ca-checkout-configs/action.yml:43-46`, `.github/actions/ca-checkout-configs/scripts/__tests__/unit/action.unit.spec.sh:359`

#### T-01-06: step `security-configs` (versioned) の with

- [x] **T-01-06-01**: `with.repo` は `${{ inputs.repo }}` である
  - Test ID: T-CGC-ACTCGC-18
  - Target: step `security-configs` の `with.repo`
  - Scenario: Given action.yml を静的に読む, When with.repo を読む
  - Expected: Then `${{ inputs.repo }}` に等しい
  - Source: `.github/actions/ca-checkout-configs/action.yml:53`, `.github/actions/ca-checkout-configs/scripts/__tests__/unit/action.unit.spec.sh:367`

- [x] **T-01-06-02**: `with.version` は `${{ inputs.security-configs-version }}` である
  - Test ID: T-CGC-ACTCGC-19
  - Target: step `security-configs` の `with.version`
  - Scenario: Given action.yml を静的に読む, When with.version を読む
  - Expected: Then `${{ inputs.security-configs-version }}` に等しい
  - Source: `.github/actions/ca-checkout-configs/action.yml:54`, `.github/actions/ca-checkout-configs/scripts/__tests__/unit/action.unit.spec.sh:372`

- [x] **T-01-06-03**: `with.version-required` は `"true"` である
  - Test ID: T-CGC-ACTCGC-20
  - Target: step `security-configs` の `with.version-required`
  - Scenario: Given action.yml を静的に読む, When with.version-required を読む
  - Expected: Then 引用符つきで `"true"` に等しい
  - Source: `.github/actions/ca-checkout-configs/action.yml:55`, `.github/actions/ca-checkout-configs/scripts/__tests__/unit/action.unit.spec.sh:377`

- [x] **T-01-06-04**: `with.path` は `configs/security-configs` である
  - Test ID: T-CGC-ACTCGC-21
  - Target: step `security-configs` の `with.path`
  - Scenario: Given action.yml を静的に読む, When with.path を読む
  - Expected: Then `configs/security-configs` に等しい
  - Source: `.github/actions/ca-checkout-configs/action.yml:56`, `.github/actions/ca-checkout-configs/scripts/__tests__/unit/action.unit.spec.sh:382`

### [Error] Error Cases

#### T-01-07: 安全でない設定がないこと

- [x] **T-01-07-01**: step `global-configs` に `continue-on-error` がない
  - Test ID: T-CGC-ACTCGC-22
  - Target: step `global-configs` のキー
  - Scenario: Given action.yml を静的に読む, When `continue-on-error` の有無を調べる
  - Expected: Then キーが存在しない (終了コード 1)
  - Source: `.github/actions/ca-checkout-configs/action.yml:40-46`, `.github/actions/ca-checkout-configs/scripts/__tests__/unit/action.unit.spec.sh:389`

- [x] **T-01-07-02**: step `security-configs` に `continue-on-error` がない
  - Test ID: T-CGC-ACTCGC-23
  - Target: step `security-configs` のキー
  - Scenario: Given action.yml を静的に読む, When `continue-on-error` の有無を調べる
  - Expected: Then キーが存在しない (終了コード 1)
  - Source: `.github/actions/ca-checkout-configs/action.yml:49-56`, `.github/actions/ca-checkout-configs/scripts/__tests__/unit/action.unit.spec.sh:394`

- [x] **T-01-07-03**: どちらの step にも `with.token` がない
  - Test ID: T-CGC-ACTCGC-24
  - Target: 両 step の `with.token`
  - Scenario: Given action.yml を静的に読む, When with.token を読む
  - Expected: Then 値は空である
  - Source: `.github/actions/ca-checkout-configs/action.yml:43-46,52-56`, `.github/actions/ca-checkout-configs/scripts/__tests__/unit/action.unit.spec.sh:399`

#### T-01-08: 変異コピーで検査が検出すること

- [x] **T-01-08-01**: default を `v0.0.1` に変えたコピーは default の検査と一致しない
  - Test ID: T-CGC-ACTCGC-25
  - Target: `inputs.security-configs-version.default` の検査
  - Scenario: Given default を `"v0.0.1"` に書き換えたコピー, When default を読む
  - Expected: Then `"v0.0.2"` ではなく `"v0.0.1"` を返す
  - Source: `.github/actions/ca-checkout-configs/scripts/__tests__/unit/action.unit.spec.sh:415`

- [x] **T-01-08-02**: `version-required` を消したコピーは検査と一致しない
  - Test ID: T-CGC-ACTCGC-26
  - Target: step `security-configs` の `with.version-required` の検査
  - Scenario: Given `version-required: "true"` を削除したコピー, When with.version-required を読む
  - Expected: Then 値は空である
  - Source: `.github/actions/ca-checkout-configs/scripts/__tests__/unit/action.unit.spec.sh:422`

- [x] **T-01-08-03**: `continue-on-error: true` を足したコピーは検出される
  - Test ID: T-CGC-ACTCGC-27
  - Target: step `security-configs` の `continue-on-error` の検査
  - Scenario: Given step `security-configs` に `continue-on-error: true` を足したコピー, When その値を読む
  - Expected: Then `true` を返す
  - Source: `.github/actions/ca-checkout-configs/scripts/__tests__/unit/action.unit.spec.sh:429`

---

## T-02: 不正バージョンの扱い (静的)

### [Error] Error Cases

#### T-02-01: バージョンが入力のまま必須で渡ること

- [x] **T-02-01-01**: `security-configs` の `with.version` に `||` によるフォールバックがない
  - Test ID: T-CGC-VERCGC-01
  - Target: step `security-configs` の `with.version`
  - Scenario: Given action.yml を静的に読む, When with.version を読む
  - Expected: Then `||` を含まない
  - Source: `.github/actions/ca-checkout-configs/action.yml:54`, `.github/actions/ca-checkout-configs/scripts/__tests__/unit/action.unit.spec.sh:447`

- [x] **T-02-01-02**: `security-configs` の `with.version` は空でも `""` でもない
  - Test ID: T-CGC-VERCGC-02
  - Target: step `security-configs` の `with.version`
  - Scenario: Given action.yml を静的に読む, When with.version を読む
  - Expected: Then 空文字リテラル `""` ではなく、空の値でもない
  - Source: `.github/actions/ca-checkout-configs/action.yml:54`, `.github/actions/ca-checkout-configs/scripts/__tests__/unit/action.unit.spec.sh:452`

- [x] **T-02-01-03**: フォールバックを足したコピーは検出される
  - Test ID: T-CGC-VERCGC-03
  - Target: step `security-configs` の `with.version` の検査
  - Scenario: Given version に `|| 'v0.0.1'` を足したコピー, When with.version を読む
  - Expected: Then `||` を含む
  - Source: `.github/actions/ca-checkout-configs/scripts/__tests__/unit/action.unit.spec.sh:458`

- [x] **T-02-01-04**: `security-configs` の version を `""` にしたコピーは検出される
  - Test ID: T-CGC-VERCGC-04
  - Target: step `security-configs` の `with.version` の検査
  - Scenario: Given version を `""` に書き換えたコピー, When with.version を読む
  - Expected: Then `""` を返す
  - Source: `.github/actions/ca-checkout-configs/scripts/__tests__/unit/action.unit.spec.sh:464`

---

## T-03: テスト job の静的チェック

### [Normal] Normal Cases

#### T-03-01: `test-checkout-configs` job と summary の配線

- [x] **T-03-01-01**: job の permissions は `contents: read` だけである
  - Test ID: T-CGC-WF-01
  - Target: `workflow.yml` の job `test-checkout-configs`
  - Scenario: Given テストワークフローを静的に読む, When job 本体を読む
  - Expected: Then `contents: read` を含み、`contents: write` と `id-token` を含まない
  - Source: `.github/workflows/_tests_ca_composite-actions.yml:333-340`, `.github/actions/ca-checkout-configs/scripts/__tests__/unit/action.unit.spec.sh:475`

- [x] **T-03-01-02**: 既定の呼び出しは `$/` 形式のアクション参照である
  - Test ID: T-CGC-WF-02
  - Target: step `Test ca-checkout-configs (defaults)`
  - Scenario: Given テストワークフローを静的に読む, When その step を読む
  - Expected: Then `uses: $/.github/actions/ca-checkout-configs` を含む
  - Source: `.github/workflows/_tests_ca_composite-actions.yml:348-351`, `.github/actions/ca-checkout-configs/scripts/__tests__/unit/action.unit.spec.sh:482`

- [x] **T-03-01-03**: 形式不正のケースは `not-a-version` を渡し `continue-on-error: true` である
  - Test ID: T-CGC-WF-03
  - Target: step `Test ca-checkout-configs (version=malformed)`
  - Scenario: Given テストワークフローを静的に読む, When その step を読む
  - Expected: Then `continue-on-error: true` と `security-configs-version: not-a-version` を含む
  - Source: `.github/workflows/_tests_ca_composite-actions.yml:499-505`, `.github/actions/ca-checkout-configs/scripts/__tests__/unit/action.unit.spec.sh:487`

- [x] **T-03-01-04**: 存在しないタグのケースは `v999.999.999` を渡し `continue-on-error: true` である
  - Test ID: T-CGC-WF-04
  - Target: step `Test ca-checkout-configs (version=nonexistent)`
  - Scenario: Given テストワークフローを静的に読む, When その step を読む
  - Expected: Then `continue-on-error: true` と `security-configs-version: v999.999.999` を含む
  - Source: `.github/workflows/_tests_ca_composite-actions.yml:508-514`, `.github/actions/ca-checkout-configs/scripts/__tests__/unit/action.unit.spec.sh:493`

- [x] **T-03-01-05**: 検証 step は 2 ケースの outcome が `failure` であることを要求する
  - Test ID: T-CGC-WF-05
  - Target: step `Verify invalid versions`
  - Scenario: Given テストワークフローを静的に読む, When その step を読む
  - Expected: Then 2 つの step の outcome を env で受け、どちらも `failure` を期待する
  - Source: `.github/workflows/_tests_ca_composite-actions.yml:525-549`, `.github/actions/ca-checkout-configs/scripts/__tests__/unit/action.unit.spec.sh:499`

- [x] **T-03-01-06**: summary job は `test-checkout-configs` を needs に含み、結果が success であることを要求する
  - Test ID: T-CGC-WF-07
  - Target: job `summary`
  - Scenario: Given テストワークフローを静的に読む, When summary job を読む
  - Expected: Then needs、結果の env、`= "success"` の判定の 3 つに含まれる
  - Source: `.github/workflows/_tests_ca_composite-actions.yml:1113,1128,1162`, `.github/actions/ca-checkout-configs/scripts/__tests__/unit/action.unit.spec.sh:507`

---

## T-04: Actions 上のシステムテスト

### [Normal] Normal Cases

#### T-04-01: 引数なしの呼び出しで 2 つのチェックアウトができる

- [x] **T-04-01-01**: 2 つのディレクトリが git チェックアウトになる
  - Test ID: system (`Verify checkouts and outputs`)
  - Target: `configs/global-configs`, `configs/security-configs`
  - Scenario: Given 引数なしでアクションを呼ぶ, When `git rev-parse --is-inside-work-tree` を実行する
  - Expected: Then どちらも `true` である
  - Source: `.github/workflows/_tests_ca_composite-actions.yml:353-386`

- [x] **T-04-01-02**: `configs/security-configs` の HEAD が `v0.0.2` タグのコミットと一致する
  - Test ID: system (`Verify checkouts and outputs`)
  - Target: `configs/security-configs`
  - Scenario: Given 引数なしでアクションを呼ぶ, When `git ls-remote` の `v0.0.2^{}` と HEAD を比べる
  - Expected: Then 一致する
  - Source: `.github/workflows/_tests_ca_composite-actions.yml:353-386`

- [x] **T-04-01-03**: output `global-configs` は `aglabo/global-configs@latest / configs/global-configs` である
  - Test ID: system (`Verify checkouts and outputs`)
  - Target: output `global-configs`
  - Scenario: Given 引数なしでアクションを呼ぶ, When output を読む
  - Expected: Then `aglabo/global-configs@latest / configs/global-configs` に等しい
  - Source: `.github/workflows/_tests_ca_composite-actions.yml:353-386`

- [x] **T-04-01-04**: output `security-configs` は `aglabo/global-configs@v0.0.2 / configs/security-configs` である
  - Test ID: system (`Verify checkouts and outputs`)
  - Target: output `security-configs`
  - Scenario: Given 引数なしでアクションを呼ぶ, When output を読む
  - Expected: Then `aglabo/global-configs@v0.0.2 / configs/security-configs` に等しい
  - Source: `.github/workflows/_tests_ca_composite-actions.yml:353-386`

### [Error] Error Cases

#### T-04-02: 不正なバージョンで失敗する

- [x] **T-04-02-01**: 形式不正のバージョン `not-a-version` でアクションが失敗する
  - Test ID: system (`Test ca-checkout-configs (version=malformed)`)
  - Target: アクション全体
  - Scenario: Given `security-configs-version: not-a-version`, When アクションを呼ぶ
  - Expected: Then step の outcome が `failure` である
  - Source: `.github/workflows/_tests_ca_composite-actions.yml:499-505,525-549`

- [x] **T-04-02-02**: 存在しないタグ `v999.999.999` でアクションが失敗する
  - Test ID: system (`Test ca-checkout-configs (version=nonexistent)`)
  - Target: アクション全体
  - Scenario: Given `security-configs-version: v999.999.999`, When アクションを呼ぶ
  - Expected: Then step の outcome が `failure` である
  - Source: `.github/workflows/_tests_ca_composite-actions.yml:508-514,525-549`

---

## T-05: どのテストも覆っていない項目

### [Edge] Edge Cases

#### T-05-01: 未検証の呼び出し形態

- [ ] **T-05-01-01**: [INFERRED] 外部リポジトリから呼んだとき、`$/` が `aglabo/ci-platform` の同じ ref に解決される
  - Test ID: (なし)
  - Target: 内部アクション `_ca-checkout-repos` の解決
  - Scenario: Given 別リポジトリのワークフロー, When `aglabo/ci-platform/.github/actions/ca-checkout-configs@<ref>` を呼ぶ
  - Expected: Then `_ca-checkout-repos` が解決され、2 つのチェックアウトが成功する
  - Source: なし。`$/` は GitHub の公式ドキュメントに記述がなく、既存テストは同一リポジトリ内の呼び出しだけである (`.github/workflows/_tests_ca_composite-actions.yml:348-351`)

- [x] **T-05-01-02**: [INFERRED] `repo` を既定値以外にしたとき、そのリポジトリがチェックアウトされる
  - Test ID: system (`Verify non-default repo`)
  - Target: 入力 `repo`
  - Scenario: Given `v<X>.<Y>.<Z>` タグを持つ別のリポジトリ (`actions/checkout`), When `repo` にそれを渡して呼ぶ
  - Expected: Then 2 つのチェックアウトと 2 つの出力がそのリポジトリを指す
  - Source: `.github/workflows/_tests_ca_composite-actions.yml:390-432`

---

## Open Questions

- Issue #256 の元の案は入力が `version` と `path` だった。実装は `repo` と `security-configs-version` で、パスは固定である。コードを正とした。
- `$/` 形式は、外部リポジトリからの解決が未検証である (T-05-01-01)。
- `latest` を「デフォルトブランチ」とする決定は、DR に残っていない。
- `contents: read` だけで動くことの根拠は、テスト job の permissions のみである。composite action の `action.yml` には permissions を書けない。
- `fetch-depth: 1`、`persist-credentials: false`、バージョン形式の検証は、内部アクション `_ca-checkout-repos` 側にある。本書の範囲外である。
- ShellSpec の `T-CGC-WF-06` は欠番である (テストの削除で番号が空いた)。

---

## Change History

| Version | Date       | Changes                                                                                                                               |
| ------- | ---------- | ------------------------------------------------------------------------------------------------------------------------------------- |
| 1.0.0   | 2026-12-12 | Reverse engineered by /deckrd rev                                                                                                     |
| 1.0.1   | 2026-12-29 | Rename test IDs, correct the default security-configs tag to v0.0.2 and T-01-08-01, recompute source line citations, close T-05-01-02 |
