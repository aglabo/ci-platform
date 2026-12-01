---
title: "Decision Records: Tool Workflows"
module: "reusable-workflows/tool-workflows"
status: Draft
version: 1.0.0
created: "2026-12-01"
---

<!-- markdownlint-disable line-length -->

## DR-01: 再利用可能ワークフローは本リポジトリ内で組み立てる

- Status: Accepted
- Context: 品質検査は外部の `aglabo/.github` の再利用可能ワークフローに依存していた。
- Decision: ワークフローは本リポジトリに置き、本リポジトリの Composite Action で組み立てる。
- Alternatives:
  - 外部の再利用可能ワークフローを呼ぶ。外部の可用性に左右されるため不採用。
- Rationale: 版の管理を一元化できる。
- Related: REQ-F-002
- 統合前の決定: actionlint DR-01・DR-03、betterleaks DR-01・DR-03、ghalint DD-01

---

## DR-02: トリガーは `workflow_call` だけとする

- Status: Accepted
- Context: 品質検査は呼び出し元のワークフローから実行する。
- Decision: 再利用可能ワークフローのトリガーは `workflow_call` だけとする。
- Related: REQ-F-001
- 統合前の決定: actionlint DR-02、ghalint REQ-C-003

---

## DR-03: 環境を検証してから、直前の成功を条件に各ステップを実行する

- Status: Accepted
- Context: 環境の検証に失敗した場合は、ツールの導入や検査の前に停止する必要がある。
- Decision: ツールの導入前に環境を検証する。後続の各ステップは、直前のステップの `outcome` が成功の場合だけ実行する。`scan-secretlint` の環境検証は DR-15 に従う。
- Rationale: 副作用や検査の前に停止できる。
- Related: REQ-NF-005
- 統合前の決定: actionlint DR-07、betterleaks DR-02、ghalint DD-04

---

## DR-04: ツールのバージョンは入力で指定でき、既定値を持つ

- Status: Accepted
- Context: 呼び出し元は版を指定せずに検査でき、必要な場合は版を指定できる必要がある。
- Decision: バージョンは入力で受け取り、省略時の既定値をワークフローに定義する。
- Rationale: 呼び出し元は版を指定せずにワークフローを使える。
- Related: REQ-F-003
- 統合前の決定: actionlint DR-04、betterleaks DR-04

---

## DR-05: 設定ファイルは入力、ローカル、グローバルの順に解決する

- Status: Accepted
- Context: リポジトリは中央の設定を上書きできる必要がある。ローカルの `runners/run-*.sh` も上書きを許している。
- Decision:
  - 決定 1: `_ca-resolve-config` で、明示入力、リポジトリ内のファイル、設定リポジトリのファイルの順に解決する。
  - 決定 2: 設定リポジトリは `aglabo/global-configs` を使う。betterleaks だけは入力で差し替えられる。
- Alternatives:
  - グローバルの設定だけを使う。リポジトリごとの上書きができないため不採用。
  - ローカルの設定だけを使う。全リポジトリが複製を持つ必要があるため不採用。
- Rationale: 品質ワークフローとローカルの runner で同じ優先順位になる。
- Trade-offs: 明示入力の誤りは失敗になり、他の候補に切り替わらない。
- Related: REQ-F-004, REQ-F-005, REQ-F-104
- 統合前の決定: actionlint DR-05、betterleaks DR-05・DR-07・DR-08、ghalint DD-02、lint-documents DR-03

---

## DR-06: 検査の失敗はジョブの失敗とし、失敗時だけレポートを残す

- Status: Accepted
- Context: 検査結果は品質ゲートであり、失敗の理由は実行後にも確認できる必要がある。
- Decision: ツールの非ゼロ終了はジョブの失敗とする。レポートは失敗時だけアップロードする。`scan-secretlint` のレポートは DR-15 に従う。
- Alternatives:
  - 失敗しても継続する。違反が品質ゲートを通過するため不採用。
  - 常にレポートをアップロードする。成功時の保存容量が無駄になるため不採用。
- Rationale: 失敗の証跡がアーティファクトに残る。
- Related: REQ-F-006, REQ-NF-006
- 統合前の決定: actionlint DR-06・DD-012、betterleaks DR-06、ghalint DD-05、actions-lock DR-02

---

## DR-07: 権限、資格情報、実行時間を固定して制限する

- Status: Accepted
- Context: 品質検査はリポジトリの読み取りだけで実行できる。
- Decision: 権限は `contents: read` だけとする。チェックアウトで資格情報を保持しない。タイムアウトは固定値とする。
- Alternatives:
  - タイムアウトを入力にする。固定値で暴走を防ぐ方針のため不採用。
- Rationale: 不要な権限と、終わらないジョブを防げる。
- Related: REQ-NF-001, REQ-NF-002, REQ-NF-004
- 統合前の決定: actionlint DR-08・DD-011

---

## DR-08: `gh actions-lock` は版を固定した拡張として導入する

- Status: Accepted
- Context: `gh-actions-lock` は GitHub CLI の拡張として配布され、`ca-setup-tool` が展開できるリリースバイナリではない。
- Decision: `gh extension install` に `--pin` を指定して導入する。
- Alternatives:
  - 最新の拡張を導入する。検査の規則が予告なく変わるため不採用。
  - `ca-setup-tool` で導入する。単純なリリースアーカイブではないため不採用。
- Rationale: 固定したタグは検査の再現性を保つ。
- Trade-offs: 既定値は手作業で更新する。
- Related: REQ-F-003, REQ-F-101
- 統合前の決定: actions-lock DR-01

---

## DR-09: actions-lock では設定ファイルを扱わない

- Status: Accepted
- Context: 他の品質ワークフローはバイナリを導入して設定を解決するが、`gh actions-lock` には設定がない。
- Decision: 環境検証には `ca-validate-environment` を使う。設定の入力は持たず、バイナリも導入しない。
- Alternatives:
  - 対称性のために `config` 入力を追加する。読む設定がないため不採用。
- Rationale: 要件を満たす最小の構成になる。
- Trade-offs: ステップの並びが他の品質ワークフローと異なる。
- Related: REQ-F-101, REQ-F-102
- 統合前の決定: actions-lock DR-03

---

## DR-10: 文書 lint は変更ファイルだけを対象にする

- Status: Accepted
- Context: リポジトリ全体の lint は遅く、変更と無関係な指摘が出る。Markdown を変更しないコミットも多い。
- Decision:
  - 決定 1: 変更ファイルの一覧を 1 つのジョブで作り、lint ジョブはジョブ出力で受け取る。
  - 決定 2: 対象が 0 件の場合、lint ジョブはスキップする。
- Alternatives:
  - 各 lint ジョブで一覧を作る。処理が重複し、ジョブ間で対象の食い違う可能性があるため不採用。
  - 全ファイルを lint する。遅く、無関係な指摘が増えるため不採用。
  - 空の対象で lint ジョブを実行する。準備の時間がかかり、空の一覧でエラーになる可能性があるため不採用。
- Rationale: 全 lint が同じファイルを対象にし、結果が速く得られる。
- Trade-offs: 全履歴を取得するジョブが必要になる。スキップは、スキップを許す必須チェックで成功扱いになる。
- Related: REQ-F-107, REQ-F-108
- 統合前の決定: lint-documents DR-01・DR-05

---

## DR-11: 文書 lint はツールごとに独立したジョブにする

- Status: Accepted
- Context: 文書の検査ツールは、設定と失敗レポートがそれぞれ異なる。
- Decision: ツールごとにジョブを分け、lint ジョブ同士に依存関係を持たせない。
- Alternatives:
  - 1 つのジョブで順に実行する。最初の失敗で残りの結果が見えなくなるため不採用。
- Rationale: 1 回の実行で全ツールの指摘が分かる。
- Trade-offs: ツールの導入と設定の取得がジョブごとに繰り返される。
- Related: REQ-F-109
- 統合前の決定: lint-documents DR-02

---

## DR-12: ドキュメントツールは `agla-doc-tools` を指定の ref で導入する

- Status: Accepted
- Context: 文書の検査ツールとその規則は `aglabo/agla-doc-tools` でまとめて管理している。
- Decision: `ca-setup-repo` で、入力で指定する ref の `agla-doc-tools` を導入する。
- Alternatives:
  - 各ツールを npm から個別に導入する。規則が共有リポジトリと食い違うため不採用。
- Rationale: 1 つの ref で全ツールの版が固定される。
- Trade-offs: pnpm の版をツールのリポジトリに合わせる必要がある。
- Related: REQ-F-110
- 統合前の決定: lint-documents DR-04

---

## DR-13: secretlint は独立したジョブとして実行する

- Status: Accepted
- Context: `ru-scan-secrets.yml` は betterleaks で走査しており、secretlint は規則の異なる 2 つ目の検出器になる。
- Decision: `scan-secretlint` を独立したジョブにし、`scan-betterleaks` との依存関係を持たせない。
- Alternatives:
  - betterleaks のジョブのステップにする。一方の失敗で結果が隠れ、準備も異なるため不採用。
  - 別のワークフローにする。呼び出し元が 2 つのワークフローを呼ぶ必要があるため不採用。
- Rationale: 1 回の呼び出しで両方の結果が得られる。
- Trade-offs: 2 つのジョブが入力の一覧を共有する。
- Related: REQ-F-105
- 統合前の決定: secretlint DR-01

---

## DR-14: secretlint の実行は `ca-run-secretlint` に委ねる

- Status: Accepted
- Context: バージョンの検証、pnpm の準備、secretlint の呼び出しは `ca-run-secretlint` が担う。
- Decision: ジョブはバージョン入力を加工せずに Action へ渡す。
- Alternatives:
  - ワークフローでもバージョンを検証する。規則が重複して食い違うため不採用。
- Rationale: バージョンの規則が 1 箇所にまとまる。
- Trade-offs: 不正なバージョンは Action の中で失敗する。
- Related: REQ-F-106
- 統合前の決定: secretlint DR-02

---

## DR-15: secretlint のジョブは環境検証、設定、レポートを持たない

- Status: Accepted
- Context: secretlint v14 は設定を内蔵し、検出結果をログに出力する。
- Decision: `scan-secretlint` はチェックアウトと走査の 2 ステップだけとする。
- Rationale: 要件を満たす最小のジョブになる。
- Trade-offs: 失敗の証跡はログだけになる。環境検証とレポートの追加は未解決の論点として残す。
- Related: REQ-F-105, REQ-F-106
- 統合前の決定: secretlint DR-03

---

## DR-16: ツールとアクションの版は設計文書に書かない

- Status: Accepted
- Context: 統合前の文書は、既定バージョンやアクションの参照タグを複数の箇所に書いていた。版を上げるたびに文書の修正が必要で、参照タグはワークフローより古いまま残った。
- Decision: 入力の既定値とアクションの参照タグは、ワークフローの定義を正とする。設計文書には、互換性の下限など制約となる版だけを書く。
- Alternatives:
  - 版を更新するたびに全文書を直す。修正漏れが起きており、作業量に見合わないため不採用。
- Rationale: 版の更新で設計文書を直さずに済み、食い違いが減る。
- Trade-offs: 既定値を知るにはワークフローを開く必要がある。
- Related: REQ-F-003, REQ-C-002

---

## Change History

| Date       | Version | Description                                                         |
| ---------- | ------- | ------------------------------------------------------------------- |
| 2026-12-01 | 1.0.0   | Consolidate decisions of six modules as DR-01..DR-15, and add DR-16 |
