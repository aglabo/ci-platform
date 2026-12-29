---
title: "Design Specification: Publish Docs - Publish"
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

この仕様は、次の 2 つの振る舞いを定めます。

- ある実行がサイトを公開するかどうかの判定
- ビルド済みの成果物を GitHub Pages へ公開する操作

<!-- impl-note: 公開判定は内部専用の Composite Action `_ca-check-publish` で実現し、判定スクリプトは ShellSpec で単体テストする -->
<!-- impl-note: 公開操作は Composite Action `ca-publish-docs` で実現する。テストは静的検査だけとし、実際の公開は `ci-publish-docs.yml` を使う最初のリリースで確認する -->

### 1.2 Scope

この仕様は、公開判定と公開操作の振る舞いの規則と分類の意味を定義します。
対象の要件は REQ-F-006、REQ-F-007、REQ-F-008 です。

実装の詳細は対象外です。

Section 3〜5 の各項目は、次のいずれかの `Class` を持ちます。

| Class       | Meaning                                                                  |
| ----------- | ------------------------------------------------------------------------ |
| `Contract`  | モジュールの外から観測できる外部インターフェース。変更は破壊的変更です   |
| `Guarantee` | インターフェースの形には現れないが、実装が常に守る性質                   |
| `Extension` | 将来の拡張。今は実装せず、現在の設計が妨げてはならないことだけを記します |

### 1.3 Terminology

用語は `universal-dictionary.md` に従います。定義は辞書だけにあります。
この仕様は UD-ID で用語を参照し、再定義しません。

| UD-ID       | Term                   |
| ----------- | ---------------------- |
| UD-CAL-001  | 呼び出し元リポジトリ   |
| UD-SITE-001 | ドキュメントサイト     |
| UD-SITE-002 | Pages アーティファクト |
| UD-PUB-001  | 対象コミット           |
| UD-PUB-002  | リリースタグ           |
| UD-PUB-003  | 公開条件               |
| UD-PUB-004  | 公開判定               |

---

## 2. Design Principles

### 2.1 Classification Philosophy

- 公開するかどうかは、公開条件 (UD-PUB-003) だけで決めます。
- 公開判定 (UD-PUB-004) の結果は、「公開する」「公開しない」「判定できない」の 3 つを区別します。
- 「公開しない」は正常な結果です。「判定できない」はエラーです。
- 公開判定は、実行を起動した ref ではなく対象コミット (UD-PUB-001) を対象にします。

### 2.2 Design Assumptions

- 呼び出し元リポジトリ (UD-CAL-001) の GitHub Pages の Source は「GitHub Actions」に設定されています。
- 公開するジョブは、`pages: write` と `id-token: write` の権限を持ちます。
- 公開するジョブは、`github-pages` 環境を使います。
- 公開判定は、対象コミット (UD-PUB-001) と `main` の履歴、およびタグを参照できる状態で実行します。
- 公開の基準ブランチは `main` です。
- 公開済みのリリースタグ (UD-PUB-002) は、移動や削除をしない運用とします。
- イベントの種類はリポジトリの情報なしで判定できるため、最初に評価します。

### 2.3 External Design Summary

#### Feature Decomposition

| Unit     | Responsibility                                                     | REQ Coverage         |
| -------- | ------------------------------------------------------------------ | -------------------- |
| 公開判定 | 実行が公開条件 (UD-PUB-003) を満たすかを決める                     | REQ-F-007, REQ-F-008 |
| 公開操作 | Pages アーティファクト (UD-SITE-002) を公開し、公開先の URL を返す | REQ-F-006            |

#### Unit Interaction Map

```text
+------------------+   publish: yes   +------------------+
|  Publish Check   | ---------------> |    Publisher     |
|   (build job)    |                  |   (deploy job)   |
+------------------+                  +------------------+
         |                                     |
         | publish: no / error                 v
         v                              [GitHub Pages]
   (publisher not run)
```

公開操作は、公開判定 (UD-PUB-004) が「公開する」を返し、ビルドが成功した場合にだけ実行します。

#### Data Flow Diagram

```text
[Event, Target Commit, History, Tags] --> [Publish Check] --> [yes / no]
                                                |
                                                v
                                             [error]

[yes] + [Pages Artifact] --> [Publisher] --> [page_url]
                                  |
                                  v
                               [error]
```

### 2.4 Non-Goals

- pnpm 以外のパッケージマネージャーへの対応 ← REQ: Out of Scope
- GitHub Pages 以外のホスティングへの公開 ← REQ: Out of Scope

### 2.5 Behavioral Design Decisions

| ID    | Decision                                                                                      | Rationale                    | Affected Rules             | Status |
| ----- | --------------------------------------------------------------------------------------------- | ---------------------------- | -------------------------- | ------ |
| DD-02 | ビルドと公開を分け、公開の権限を公開するジョブに限る                                          | 権限を最小限にする           | R-006, R-007, R-008        | Active |
| DD-04 | 公開は、`main` に含まれ、リリースタグ (UD-PUB-002) を持つコミットの push または手動実行に限る | リリースした版だけを公開する | R-001, R-003, R-004, R-005 | Active |

DD の番号は、requirements.md の Design Decisions の No. に対応します。

**Status Values:**

- `Active` — この仕様で有効です
- `Promoted → DR-xx` — 正式な Decision Record に昇格しています (Section 2.6)

### 2.6 Related Decision Records

現在、この仕様に影響する Decision Record はありません。

### 2.7 DD to DR Promotion Criteria

昇格は人が判断します。次の場合は DD の昇格を検討します。

1. 複数の仕様やモジュールに影響する
2. 将来の設計の選択肢を制約する
3. 有力な代替案が複数あった
4. 外部の関係者によるレビューが必要です

この仕様に閉じる判断や、代替案がない判断は DD のままにします。
昇格する場合は `/deckrd dr --add` を実行し、DD の Status を更新します。

---

## 3. Behavioral Specification

### 3.1 Input Domain

| Item                      | Class     | Description                                                                                                  |
| ------------------------- | --------- | ------------------------------------------------------------------------------------------------------------ |
| イベントの種類            | Contract  | 実行を起動したイベントです。公開の対象は push と `workflow_dispatch` だけです                                |
| 対象コミット (UD-PUB-001) | Contract  | 実行時の `github.sha` が示すコミットです                                                                     |
| 対象コミットのタグ        | Contract  | 対象コミットに付いたタグです。0 個以上あります                                                               |
| アーティファクト名        | Contract  | 公開操作の入力です。公開する Pages アーティファクト (UD-SITE-002) を指定します。既定値は `github-pages` です |
| 公開する成果物            | Contract  | 同じ実行でアップロードされた Pages アーティファクトです                                                      |
| `main` の履歴             | Guarantee | 公開判定 (UD-PUB-004) は、対象コミットが `main` の祖先かを確かめられる履歴を参照します                       |

<!-- impl-note: アーティファクト名の入力は `artifact-name` とする -->
<!-- impl-note: 公開判定は、ビルドジョブ内のステップで全履歴を取得して (`fetch-depth: 0`) 実行する。判定結果はジョブの出力として渡し、デプロイジョブの実行条件にする -->
<!-- impl-note: `_ca-check-publish` はステップとして同期的に実行する。成功時は公開の可否を返し、情報を読み取れない場合は失敗とする。入出力の名前は未定 -->
<!-- impl-note: 注釈付きタグは、指しているコミットまで解決して照合する -->
<!-- impl-note: リリースタグの照合は `^v[0-9]+\.[0-9]+\.[0-9]+$` とする -->

### 3.2 Output Semantics

| Item           | Class     | Description                                                                        |
| -------------- | --------- | ---------------------------------------------------------------------------------- |
| 公開する       | Contract  | 公開条件 (UD-PUB-003) をすべて満たします。公開操作を実行します                     |
| 公開しない     | Contract  | 公開条件を満たしません。判定は成功とし、公開操作をスキップします                   |
| 判定エラー     | Contract  | 判定に必要な情報を読み取れません。ビルドジョブは失敗し、公開しません               |
| `page_url`     | Contract  | 公開に成功した場合に、公開先の URL を返します                                      |
| 公開エラー     | Contract  | 公開に失敗した場合は、公開操作が失敗します。有効な `page_url` は返しません         |
| 公開の限定     | Guarantee | 公開判定 (UD-PUB-004) が「公開する」を返していない実行では、サイトは公開されません |
| 判定対象の一致 | Guarantee | ビルドと公開判定は、同じ対象コミット (UD-PUB-001) を扱います                       |

<!-- impl-note: 公開操作は `actions/deploy-pages` を使う。出力は `page_url`。ステップは公開の完了を待って成否を返す想定 (この動作は未確認) -->

---

## 4. Decision Rules

評価は次の順序で行います。R-001〜R-005 が公開判定 (UD-PUB-004)、R-006〜R-008 が判定後の公開の扱いです。
該当する規則が結果を確定した場合、後続の判定規則は評価しません。

| Rule ID | Step | Class    | Condition                                                               | Outcome                                  |
| ------- | ---: | -------- | ----------------------------------------------------------------------- | ---------------------------------------- |
| R-001   |    1 | Contract | イベントが push でも `workflow_dispatch` でもない (pull request を含む) | 公開しない                               |
| R-002   |    2 | Contract | `main`、判定に必要な履歴、またはタグを読み取れない                      | 判定エラー。ビルドジョブが失敗する       |
| R-003   |    3 | Contract | 対象コミット (UD-PUB-001) が `main` に含まれない                        | 公開しない                               |
| R-004   |    4 | Contract | 対象コミットにリリースタグ (UD-PUB-002) が 1 つもない                   | 公開しない                               |
| R-005   |    5 | Contract | R-001〜R-004 のいずれにも該当しない                                     | 公開する                                 |
| R-006   |    6 | Contract | 判定結果が「公開しない」                                                | 公開操作をスキップする。ビルドは実行する |
| R-007   |    7 | Contract | 判定結果が「公開する」で、ビルドは成功したが、公開操作に失敗する        | 公開エラー                               |
| R-008   |    8 | Contract | 判定結果が「公開する」で、ビルドと公開操作が成功する                    | サイトを公開し、`page_url` を返す        |

順序の入れ替えは認めません。

- 「`main` に含まれる」とは、対象コミットが `main` の祖先である状態です。`main` の先端を含みます。
- ビルドが失敗した場合の扱い (REQ-F-012) は、`specifications-workflow.md` が定めます。

---

## 5. Edge Cases

対象コミット (UD-PUB-001) とリリースタグ (UD-PUB-002) に関する境界事例です。
特に記載がない限り、イベントは push または `workflow_dispatch` です。

| Input                                                                                | Class    | Classification                                 | REQ                  | Rationale                                              |
| ------------------------------------------------------------------------------------ | -------- | ---------------------------------------------- | -------------------- | ------------------------------------------------------ |
| 1 つのコミットに複数のタグがあり、そのうち 1 つ以上がリリースタグ                    | Contract | 他の条件を満たせば公開する                     | REQ-F-007            | リリースタグが 1 つあれば条件を満たします              |
| `-pre` などの接尾辞を持つタグだけがある                                              | Contract | 公開しない                                     | REQ-F-007, REQ-F-008 | 接尾辞を持つタグはリリースタグではありません           |
| `vX.Y.Z` 形式でないタグ (`v1`、`v1.2`、`1.2.3` など) だけがある                      | Contract | 公開しない                                     | REQ-F-007, REQ-F-008 | 形式が一致しません                                     |
| 数字に先頭のゼロがあるタグ (`v01.2.3` など) がある                                   | Contract | リリースタグとして扱う                         | REQ-F-007            | `X`、`Y`、`Z` は 1 桁以上の数字であればよい            |
| `main` の先端ではない祖先コミットにリリースタグがある                                | Contract | 公開する                                       | REQ-F-007            | 祖先は `main` に含まれます                             |
| 古いリリースタグのコミットを手動で実行する                                           | Contract | 公開する。サイトは古い版の内容に戻る           | REQ-F-007            | 公開条件は版の新旧を比較しません                       |
| `main` 以外の ref から手動実行し、対象コミットが `main` に含まれ、リリースタグを持つ | Contract | 「公開する」と判定する (Section 7 の #1)       | REQ-F-007            | 判定は ref ではなく対象コミットで行います              |
| リリースタグの push 時点で、コミットがまだ `main` に含まれない                       | Contract | 公開しない                                     | REQ-F-007, REQ-F-008 | その後の `main` への反映は、この実行の結果を変えません |
| タグのないコミットを `main` に push する                                             | Contract | 公開しない                                     | REQ-F-007, REQ-F-008 | リリースした版ではありません                           |
| `main` とリリースタグを同時に push する                                              | Contract | 各実行が独立に判定し、二重に公開する場合がある | REQ-F-007            | 公開の直列化は `specifications-workflow.md` が扱います |
| リリースタグを持つコミットの pull request 実行                                       | Contract | 公開しない                                     | REQ-F-008            | イベントの条件を満たしません                           |

---

## 6. Requirements Traceability

| Requirement ID | Spec Rule                         | Notes                                    |
| -------------- | --------------------------------- | ---------------------------------------- |
| REQ-F-001      | —                                 | Covered in: `specifications-workflow.md` |
| REQ-F-002      | —                                 | Covered in: `specifications-build.md`    |
| REQ-F-003      | —                                 | Covered in: `specifications-build.md`    |
| REQ-F-004      | —                                 | Covered in: `specifications-build.md`    |
| REQ-F-005      | —                                 | Covered in: `specifications-build.md`    |
| REQ-F-006      | R-007, R-008                      | 公開操作と `page_url`                    |
| REQ-F-007      | R-001, R-002, R-003, R-004, R-005 | AC-001、AC-005、AC-006                   |
| REQ-F-008      | R-001, R-003, R-004, R-006        | AC-002、AC-005、AC-006                   |
| REQ-F-009      | —                                 | Covered in: `specifications-workflow.md` |
| REQ-F-010      | —                                 | Covered in: `specifications-workflow.md` |
| REQ-F-011      | —                                 | Covered in: `specifications-workflow.md` |
| REQ-F-012      | —                                 | Covered in: `specifications-workflow.md` |

---

## 7. Open Questions

> **Status**: COMPLETE (振る舞いの規則は確定しています。次の項目は未確認または未定義です)

| # | Question                                                                                                                                                          | Source               | Impact                                                 |
| - | ----------------------------------------------------------------------------------------------------------------------------------------------------------------- | -------------------- | ------------------------------------------------------ |
| 1 | `github-pages` 環境の deployment branch policy は、`main` 以外のブランチからの手動実行を拒否しないか (未確認)                                                     | REQ-F-007, REQ-C-005 | 判定が「公開する」でも、公開が失敗する可能性があります |
| 2 | 同環境の policy に `v*.*.*` タグの許可を追加する必要があります。現在の許可は `main` と `gh-pages` ブランチだけです。追加後の動作は未確認です                      | REQ-C-005            | 未設定の場合、タグの push から公開できません           |
| 3 | 公開するジョブは、チェックアウトなし、`pages: write` と `id-token: write` だけで成功するか (未確認)。同一リポジトリのアクションを `$/` で参照できるかも未確認です | REQ-F-006, REQ-C-004 | ジョブの権限と手順が変わる可能性があります             |
| 4 | `$/` の参照は、外部の呼び出し元で解決できるか (未確認)                                                                                                            | REQ-C-004            | 呼び出し元で公開操作を利用できない可能性があります     |

---

## 8. Change History

| Date       | Version | Description           |
| ---------- | ------- | --------------------- |
| 2026-12-29 | 1.0.0   | Initial specification |
