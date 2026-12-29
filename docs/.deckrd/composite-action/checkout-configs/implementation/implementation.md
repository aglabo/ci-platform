---
title: "Implementation Plan: checkout-configs"
based-on: tasks/tasks.md v1.0.0
status: Draft
version: 1.0.0
created: "2026-12-12"
module: "composite-action/checkout-configs"
generated_by: "deckrd rev"
---

<!-- textlint-disable ja-technical-writing/sentence-length -->
<!-- textlint-disable ja-technical-writing/max-comma -->
<!-- markdownlint-disable no-duplicate-heading line-length -->

> `based-on` について: このモジュールの rev チェーンには `specifications.md` が存在しない。
> そのため、テンプレートの `specifications.md v{{SPEC_VERSION}}` の代わりに、直接の入力である `tasks/tasks.md v1.0.0` を指定した。
> `specifications.md` を後で逆生成する場合は、`based-on` を更新する。

## 1. Overview

### 1.1 Purpose

公開 composite action `ca-checkout-configs` (`checkout-configs`) の実装を、コードから逆算した 4 フェーズに整理する。
アクションは設定リポジトリ (既定 `aglabo/global-configs`) を 2 回チェックアウトする。
最新 (デフォルトブランチ) を `configs/global-configs` に、固定バージョンのタグ (既定 `v0.0.1`) を `configs/security-configs` に置く。

- フェーズ構成は、ファイルの責務の境界 (`action.yml` / 静的テスト / システムテスト) から導いた。
- 実際のコミット履歴は入力にない。そのため、コミット単位はファイルのまとまりから推定したもので、各コミット見出しに `[INFERRED]` を付けた。
- 各 Action の根拠は `Source:` 行に示し、タスクとの対応は `tasks/tasks.md#<heading>` で示した。

Source: `.github/actions/ca-checkout-configs/action.yml:11-16`, tasks/tasks.md#Conventions

### 1.2 Reference

- Prior Art / Reference PR: [INFERRED] 入力に PR 番号はない。tasks.md の Open Questions に Issue #256 への言及がある (tasks/tasks.md#Open Questions)。
- Specifications: なし。`specifications.md` はこの rev チェーンにまだ存在しない。
- Source Document: `tasks/tasks.md` (tasks/tasks.md#Task Summary)
- 依存 (範囲外): 内部アクション `_ca-checkout-repos` が、入力の検証 (`validate-inputs`)、`fetch-depth: 1`、`persist-credentials: false`、`checked-out` 出力の生成を担う。本書はその振る舞いを扱わず、呼び出し側の配線だけを扱う。
  Source: `.github/actions/_ca-checkout-repos/action.yml:41-77`, tasks/tasks.md#Conventions

---

## 2. Implementation Plan

### Phase 1: action.yml のメタデータ・inputs・outputs

対応する tasks: tasks/tasks.md#T-01-01 (メタデータ), tasks/tasks.md#T-01-02 (inputs), tasks/tasks.md#T-01-03 (outputs)

#### Commit 1: [INFERRED] feat(ca-checkout-configs): add action metadata

- `name` を `checkout-configs` にし、`description` に「2 回チェックアウト」「`contents: read` だけで動く」と記す。
  Source: `.github/actions/ca-checkout-configs/action.yml:11-16`, tasks/tasks.md#T-01-01
- `runs.using` を `composite` にする。
  Source: `.github/actions/ca-checkout-configs/action.yml:36-37`, tasks/tasks.md#T-01-01

#### Commit 2: [INFERRED] feat(ca-checkout-configs): add inputs repo and security-configs-version

- inputs は `repo` と `security-configs-version` の 2 つだけにする。
  Source: `.github/actions/ca-checkout-configs/action.yml:18-26`, tasks/tasks.md#T-01-02
- `repo` は `required: false` で、既定値は `"aglabo/global-configs"` にする。
  Source: `.github/actions/ca-checkout-configs/action.yml:19-22`, tasks/tasks.md#T-01-02
- `security-configs-version` は `required: false` で、既定値は `"v0.0.1"` にする。2 つの input とも空でない description を持つ。
  Source: `.github/actions/ca-checkout-configs/action.yml:20,23-26`, tasks/tasks.md#T-01-02

#### Commit 3: [INFERRED] feat(ca-checkout-configs): add outputs global-configs and security-configs

- outputs は `global-configs` と `security-configs` の 2 つだけにする。
  Source: `.github/actions/ca-checkout-configs/action.yml:28-34`, tasks/tasks.md#T-01-03
- 値は、それぞれ同名の step の `checked-out` 出力を参照する。
  - `global-configs`: `${{ steps.global-configs.outputs.checked-out }}` (line 31)
  - `security-configs`: `${{ steps.security-configs.outputs.checked-out }}` (line 34)

  Source: `.github/actions/ca-checkout-configs/action.yml:31,34`, tasks/tasks.md#T-01-03

### Phase 2: `_ca-checkout-repos` を呼ぶ 2 つの step

対応する tasks: tasks/tasks.md#T-01-04 (steps と呼び出し), tasks/tasks.md#T-01-05 (latest の with), tasks/tasks.md#T-01-06 (versioned の with), tasks/tasks.md#T-01-07 (安全でない設定がないこと), tasks/tasks.md#T-02-01 (バージョンが入力のまま必須で渡ること)

#### Commit 1: [INFERRED] feat(ca-checkout-configs): add latest checkout step for global-configs

- step `global-configs` (id も同名) を最初に置き、`uses: $/.github/actions/_ca-checkout-repos` で内部アクションを呼ぶ。
  Source: `.github/actions/ca-checkout-configs/action.yml:40-42`, tasks/tasks.md#T-01-04
- `with.repo` に `${{ inputs.repo }}` を渡す。
  Source: `.github/actions/ca-checkout-configs/action.yml:44`, tasks/tasks.md#T-01-05
- `with.version` を空文字 `""` にして、デフォルトブランチ (latest) を指す。
  Source: `.github/actions/ca-checkout-configs/action.yml:39,45`, tasks/tasks.md#T-01-05
- `with.path` を `configs/global-configs` にする。
  Source: `.github/actions/ca-checkout-configs/action.yml:46`, tasks/tasks.md#T-01-05
- `with.version-required` を指定せず、version を任意にする。`with.token` と `continue-on-error` も付けない。
  Source: `.github/actions/ca-checkout-configs/action.yml:40-46`, tasks/tasks.md#T-01-05, tasks/tasks.md#T-01-07

#### Commit 2: [INFERRED] feat(ca-checkout-configs): add pinned checkout step for security-configs

- step `security-configs` (id も同名) を 2 番目に置き、同じ `$/.github/actions/_ca-checkout-repos` を呼ぶ。
  Source: `.github/actions/ca-checkout-configs/action.yml:49-51`, tasks/tasks.md#T-01-04
- `with.repo` に `${{ inputs.repo }}` を渡す。
  Source: `.github/actions/ca-checkout-configs/action.yml:53`, tasks/tasks.md#T-01-06
- `with.version` に `${{ inputs.security-configs-version }}` を、`||` によるフォールバックなしで、そのまま渡す。空文字リテラルにもしない。
  Source: `.github/actions/ca-checkout-configs/action.yml:54`, tasks/tasks.md#T-02-01
- `with.version-required` を `"true"` にして、version を必須にする。
  Source: `.github/actions/ca-checkout-configs/action.yml:48,55`, tasks/tasks.md#T-01-06
- `with.path` を `configs/security-configs` にする。
  Source: `.github/actions/ca-checkout-configs/action.yml:56`, tasks/tasks.md#T-01-06
- `with.token` と `continue-on-error` は付けない。
  Source: `.github/actions/ca-checkout-configs/action.yml:49-56`, tasks/tasks.md#T-01-07

### Phase 3: 静的テスト (ShellSpec)

対応する tasks: tasks/tasks.md#T-01 (action.yml の静的チェック), tasks/tasks.md#T-02 (不正バージョンの扱い), tasks/tasks.md#T-03 (テスト job の静的チェック)

#### Commit 1: [INFERRED] test(ca-checkout-configs): add helpers for static yaml checks

- `action.unit.spec.sh` に、YAML を実行せず読むためのヘルパーを置く。実装の細部は spec ファイル側にあり、本書では列挙だけにする。
  - `_act_section`: トップレベルのキー単位で本体を取り出す。
  - `_act_child_names` / `_act_child_raw_field` / `_act_child_field`: inputs・outputs の子キーと値を読む。
  - `_act_step_names` / `_act_uses_steps` / `_act_step_with`: runs の step を読む。
  - `_act_mutant_copy`: 変異コピーを作る。
  - `_wf_job` / `_wf_step`: テストワークフローの job と step を読む。

  Source: `.github/actions/ca-checkout-configs/scripts/__tests__/unit/action.unit.spec.sh:37-187`
- step の走査は、`ca-setup-repo` のヘルパー `yaml-step.sh` を `Include` で再利用する。この依存は本アクションの外にある。
  Source: `.github/actions/ca-checkout-configs/scripts/__tests__/unit/action.unit.spec.sh:22`

#### Commit 2: [INFERRED] test(ca-checkout-configs): add T-CGC-ACTCGC static checks for action.yml

- メタデータと inputs の検査 (`T-CGC-ACTCGC-01`〜`06`, `28`〜`30`)。
  Source: `.github/actions/ca-checkout-configs/scripts/__tests__/unit/action.unit.spec.sh:196-241`, tasks/tasks.md#T-01-01, tasks/tasks.md#T-01-02
- outputs の検査 (`T-CGC-ACTCGC-07`〜`09`)。
  Source: `.github/actions/ca-checkout-configs/scripts/__tests__/unit/action.unit.spec.sh:245-258`, tasks/tasks.md#T-01-03
- steps と `uses` の検査 (`T-CGC-ACTCGC-10`〜`13`)。
  Source: `.github/actions/ca-checkout-configs/scripts/__tests__/unit/action.unit.spec.sh:262-280`, tasks/tasks.md#T-01-04
- 2 つの step の `with` の検査 (`T-CGC-ACTCGC-14`〜`21`)。
  Source: `.github/actions/ca-checkout-configs/scripts/__tests__/unit/action.unit.spec.sh:284-325`, tasks/tasks.md#T-01-05, tasks/tasks.md#T-01-06
- 安全でない設定がないことの検査 (`T-CGC-ACTCGC-22`〜`24`)。
  Source: `.github/actions/ca-checkout-configs/scripts/__tests__/unit/action.unit.spec.sh:329-343`, tasks/tasks.md#T-01-07

#### Commit 3: [INFERRED] test(ca-checkout-configs): add mutation and invalid-version checks

- 変異コピーで検査が RED になることの確認 (`T-CGC-ACTCGC-25`〜`27`)。元の `action.yml` は変更しない。
  Source: `.github/actions/ca-checkout-configs/scripts/__tests__/unit/action.unit.spec.sh:350-376`, tasks/tasks.md#T-01-08
- 不正バージョンの扱いの静的検査 (`T-CGC-VERCGC-01`〜`04`)。
  Source: `.github/actions/ca-checkout-configs/scripts/__tests__/unit/action.unit.spec.sh:383-409`, tasks/tasks.md#T-02-01

#### Commit 4: [INFERRED] test(ca-checkout-configs): add T-CGC-WF static checks for the test workflow

- `test-checkout-configs` job と summary の配線を、テキストとして検査する (`T-CGC-WF-01`〜`05`, `07`)。
  Source: `.github/actions/ca-checkout-configs/scripts/__tests__/unit/action.unit.spec.sh:414-453`, tasks/tasks.md#T-03-01
- `T-CGC-WF-06` は欠番である (Open Questions 参照)。

### Phase 4: システムテスト job と summary の配線

対応する tasks: tasks/tasks.md#T-03-01 (job と summary の配線), tasks/tasks.md#T-04-01 (2 つのチェックアウト), tasks/tasks.md#T-04-02 (不正なバージョンで失敗する)

#### Commit 1: [INFERRED] ci(ca-checkout-configs): add test-checkout-configs job with defaults call

- job `test-checkout-configs` を追加する。`runs-on: ubuntu-latest`、`timeout-minutes: 10`、`needs: setup-foundation`、`permissions: contents: read` だけにする。
  Source: `.github/workflows/_tests_ca_composite-actions.yml:329-336`, tasks/tasks.md#T-03-01
- リポジトリを `persist-credentials: false` でチェックアウトし、step `Test ca-checkout-configs (defaults)` で引数なしにアクションを `$/` 形式で呼ぶ。
  Source: `.github/workflows/_tests_ca_composite-actions.yml:338-347`, tasks/tasks.md#T-03-01

#### Commit 2: [INFERRED] ci(ca-checkout-configs): verify checkouts and outputs

- step `Verify checkouts and outputs` で、次の 4 点を確認する。
  - 2 つのディレクトリが git の作業ツリーになっている。
  - `configs/security-configs` の HEAD が、リモートの `v0.0.1^{}` (annotated tag を peel したコミット) と一致する。
  - output `global-configs` が `aglabo/global-configs@latest / configs/global-configs` に等しい。
  - output `security-configs` が `aglabo/global-configs@v0.0.1 / configs/security-configs` に等しい。

  Source: `.github/workflows/_tests_ca_composite-actions.yml:349-382`, tasks/tasks.md#T-04-01

#### Commit 3: [INFERRED] ci(ca-checkout-configs): verify invalid versions fail

- step `Test ca-checkout-configs (version=malformed)` で `security-configs-version: not-a-version` を渡し、`continue-on-error: true` にする。
  Source: `.github/workflows/_tests_ca_composite-actions.yml:386-392`, tasks/tasks.md#T-04-02
- step `Test ca-checkout-configs (version=nonexistent)` で `security-configs-version: v999.999.999` を渡し、`continue-on-error: true` にする。
  Source: `.github/workflows/_tests_ca_composite-actions.yml:395-401`, tasks/tasks.md#T-04-02
- step `Verify invalid versions` で、2 つの step の outcome がどちらも `failure` であることを要求する。
  Source: `.github/workflows/_tests_ca_composite-actions.yml:403-425`, tasks/tasks.md#T-04-02

#### Commit 4: [INFERRED] ci(ca-checkout-configs): wire test-checkout-configs into summary

- `summary` job の `needs` に `test-checkout-configs` を追加する。
  Source: `.github/workflows/_tests_ca_composite-actions.yml:989`, tasks/tasks.md#T-03-01
- 結果を env `RESULT_CHECKOUT_CONFIGS` で受ける。
  Source: `.github/workflows/_tests_ca_composite-actions.yml:1003`, tasks/tasks.md#T-03-01
- summary の表に行を出す。
  Source: `.github/workflows/_tests_ca_composite-actions.yml:1024`, tasks/tasks.md#T-03-01
- 結果が `success` でなければ `_failed=1` にする。
  Source: `.github/workflows/_tests_ca_composite-actions.yml:1035`, tasks/tasks.md#T-03-01

---

## 3. Change History

| Date       | Version | Description                       |
| ---------- | ------- | --------------------------------- |
| 2026-12-12 | 1.0.0   | Reverse engineered by /deckrd rev |

---

## Mismatches

コードと入力文書の食い違いです。コードを正としました。

| #   | 入力文書の記述                                                                                                           | コードの実際                                                                                                             | 扱い                                                                       |
| --- | ------------------------------------------------------------------------------------------------------------------------ | ------------------------------------------------------------------------------------------------------------------------ | -------------------------------------------------------------------------- |
| M-1 | tasks/tasks.md#T-03-01 の T-03-01-06 は、`= "success"` の判定の根拠を `_tests_ca_composite-actions.yml` の 1024 行とする | 判定は 1035 行 (`[ "${RESULT_CHECKOUT_CONFIGS}" = "success" ] \|\| _failed=1`) にある。1024 行は状態を表に出すだけである | Phase 4 Commit 4 では 1035 行を根拠にした。tasks.md の修正は別途必要である |

## Open Questions

- module.md の `test_scope` と test ID の接頭辞の不一致: `module.md` の `test_scope` は `CC` だが、spec のヘッダーと test ID は `CGC` を使っている。入力にその決定の根拠がなく、本書は決めていない。
- `T-CGC-WF-06` の欠番: ShellSpec の test ID に `WF-06` がない (`WF-05` の次が `WF-07`)。欠番の理由を示す根拠 (削除の記録など) が入力にない。
- **`$/` の外部リポジトリからの解決** [INFERRED]: 外部リポジトリから `aglabo/ci-platform/.github/actions/ca-checkout-configs@<ref>` を呼んだとき、`$/` が同じ ref に解決されるかは未検証である。既存テストは同一リポジトリ内の呼び出しだけである (`.github/workflows/_tests_ca_composite-actions.yml:347`)。tasks/tasks.md#T-05-01 の T-05-01-01 に対応する。
- **`repo` を既定値以外にしたときの実動作** [INFERRED]: `${{ inputs.repo }}` が渡されることは静的に確認できる (`.github/actions/ca-checkout-configs/action.yml:44,53`)。しかし、別リポジトリでの実行テストはない。tasks/tasks.md#T-05-01 の T-05-01-02 に対応する。
- コミット分割の根拠: 本書のコミット単位はファイルのまとまりからの推定で、実際の履歴ではない。履歴から確認できたのは、直近のコミットが名前変更 (`f69133d`、`0221d1e`) と文書追加 (`89e3332`、`a8e961b`) であることだけである。アクション本体を追加したコミットの履歴は入力にない。
- `latest` を「デフォルトブランチ」とする決定: DR に決定が残っていない (tasks/tasks.md#Open Questions)。コードのコメントは `an empty version checks out the default branch` と述べるだけである (`.github/actions/ca-checkout-configs/action.yml:39`)。
- `contents: read` だけで動くことの根拠: 根拠はテスト job の `permissions` だけである (`.github/workflows/_tests_ca_composite-actions.yml:335-336`)。composite action 自体は permissions を持てない。
- 入力名の変遷: Issue #256 の元の案は入力が `version` と `path` だった。実装は `repo` と `security-configs-version` で、パスは固定である。変更の経緯を示す根拠は入力にない (tasks/tasks.md#Open Questions)。
- ヘルパーの共有: spec が `ca-setup-repo` の `yaml-step.sh` に依存している (`.github/actions/ca-checkout-configs/scripts/__tests__/unit/action.unit.spec.sh:22`)。これを共有ライブラリへ移す計画の有無は、入力から分からない。
