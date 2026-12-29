---
title: "Implementation Plan: Publish Docs"
based-on: specifications.md v1.0.0
status: Draft
version: 1.0.0
created: "2026-12-30"
---

<!-- markdownlint-disable line-length -->

## 1. Overview

### 1.1 Purpose

Issue #132 に対応します。現在の `ci-publish-docs.yml` は `aglabo.github.io` 専用のため、他のリポジトリで使うには、ワークフロー全体の複製が必要です。
本計画は、ドキュメントサイトのビルドと公開を再利用可能ワークフローにします。既存サイトの公開は、その呼び出しに置き換えます。

実装順は、公開判定、ビルド、公開、ワークフロー、呼び出し側とドキュメントの順です。全フェーズを #132 の 1 つの PR にまとめます。

### 1.2 Reference

- Prior Art / Reference PR: なし (PoC と参照 PR はありません)
- Specifications:
  - `specifications/specifications-index.md`
  - `specifications/specifications-build.md`
  - `specifications/specifications-publish.md`
  - `specifications/specifications-workflow.md`

### 1.3 Implementation Direction

| Unit                  | Content                                                                                                                | Reuse                                                                                                      |
| --------------------- | ---------------------------------------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------- |
| `_ca-check-publish`   | `action.yml`、`scripts/check-publish.sh`、`scripts/_libs/check-publish.lib.sh`。公開判定を実装し、公開の可否を出力する | `_ca-resolve-sha` の構成とテスト                                                                           |
| `ca-build-docs`       | 入力検査、pnpm と Node.js の準備、lockfile を固定したインストール、スクリプト実行、出力検査、`upload-pages-artifact`   | `ca-setup-repo` の pnpm と setup-node の手順 (SHA 固定)。キャッシュは `cache: pnpm` と `**/pnpm-lock.yaml` |
| `ca-publish-docs`     | `artifact-name` を指定した `deploy-pages`。`page_url` を出力する                                                       | —                                                                                                          |
| `ru-publish-docs.yml` | build ジョブ (`fetch-depth: 0` のチェックアウト、環境検証、ビルド、公開判定) と deploy ジョブ (環境検証、公開)         | `ca-validate-environment`、`ru-qa-ghalint.yml` の構成                                                      |
| `ci-publish-docs.yml` | `$/` でワークフローを呼び出し、`v*.*.*` タグのトリガーを追加する。concurrency は維持する                               | `ci-docs-qa.yml` のジョブレベル `uses: $/` の形式                                                          |
| Docs                  | `README.md`、`README.ja.md`、`docs/reference/80-publish-docs.ja.mdx`、`index.ja.mdx`                                   | —                                                                                                          |

### 1.4 Decision Criteria

- 同一リポジトリ内の参照は、すべて `$/` を使います。
- スクリプトへの入力は `env` 経由で渡し、式展開では渡しません。
- `_libs/path.lib.sh` の `validate_path` は、そのまま再利用しません。既定値の `.` を拒否し、ルート内の絶対パスを受け付けるためです。どちらも build R-002 に反します。`ca-build-docs` は、専用のライブラリに独自の検査を持ちます。
- パッケージマネージャーに依存する処理は、`ca-build-docs` の内側に保ちます (build R-009 の制約)。pnpm 以外への対応は実装しません。
- 各コミットは、対応する ShellSpec テスト (`__tests__/unit` または `__tests__/functional`、スコープ PD) を含みます。
- `.github/workflows/*.yml` は保護領域です。変更理由は、公開手順を複製せず各リポジトリで使えるようにすることです。

### 1.5 Risks and Unverified Items

リスクは次のとおりです。

- 最初のリリースタグより前に、`github-pages` 環境のポリシーで `v*.*.*` を許可してください。これはリポジトリ設定の変更であり、コミットには含まれません。
- Phase 4 の Commit 2 以降、`main` への push だけでは公開されません。公開されるのは、リリースタグの push か、タグ付きコミットの手動実行だけです。

次の事項は未確認です。

| Item                                                                                 | When to check            |
| ------------------------------------------------------------------------------------ | ------------------------ |
| `gh actions-lock --verify` が `$/` のアクション参照を解決できるか                    | Phase 4 の Commit 1      |
| ruleset の必須チェック名が、チェック名の変更の影響を受けるか                         | Phase 4 の Commit 2 の前 |
| 外部の呼び出し元で `$/` が解決できるか。ghalint で問題が出ないか                     | 未定                     |
| deploy ジョブが、チェックアウトと `contents: read` なしで動作するか (private を含む) | 未定                     |
| fork を含む pull request のビルドが成功するか                                        | 未定                     |
| `main` 以外のブランチからの手動実行を、`github-pages` 環境が拒否しないか             | 未定                     |
| `working-directory` の `packageManager` で pnpm のバージョンが切り替わらないか       | 未定                     |
| ルートの `package.json` や `packageManager`、または lockfile がない場合の動作        | 未定                     |
| `artifact-name` を分ければ、同じ実行内の複数回のビルドで名前が衝突しないか           | 未定                     |
| 呼び出しジョブの権限が不足した場合に、実行が失敗するか (workflow R-002)              | 未定                     |
| 公開の待機中の実行が、新しい実行に置き換わるか                                       | 未定                     |

---

## 2. Implementation Plan

### Phase 1: 公開判定

#### Commit 1: `feat(_ca-check-publish): add publish judgment library`

- 公開判定のライブラリを追加する (publish R-001〜R-005、REQ-F-007、REQ-F-008)
- 結果は「公開する」「公開しない」「判定エラー」を区別し、履歴などを読み取れない場合はエラーにする
- 判定は ref ではなく、対象コミットで行う
- リリースタグは `vX.Y.Z` 形式に限り、接尾辞付きのタグは対象にしない
- publish 仕様の Edge Cases を確認する単体テストを追加する

#### Commit 2: `feat(_ca-check-publish): add entry script and action definition`

- エントリースクリプト `check-publish.sh` と `action.yml` を追加し、公開の可否を出力する
- git フィクスチャを使う機能テストを追加する
- `action.yml` の静的テストを追加する

### Phase 2: ビルドアクション

#### Commit 1: `feat(ca-build-docs): add input and output-directory checks`

- 入力の検査を追加する (build R-002、REQ-F-002)
- 空文字列、絶対パス、`..`、存在しない `working-directory` を、インストール前に失敗させる
- 出力先がないか空の場合に失敗させる検査を追加する (build R-007)
- 検査の単体テストを追加する

#### Commit 2: `feat(ca-build-docs): add build composite action`

- 入力と汎用の既定値を定義する (build R-001)
- ルートの `packageManager` の pnpm と、`node-version` の Node.js を準備する (build R-003、REQ-F-004)
- pnpm store のキャッシュを使い、キャッシュがあってもインストールは省略しない (build R-004)
- lockfile を固定してインストールし、不一致の場合は失敗させる (build R-005、REQ-F-005)
- ビルドスクリプトを実行し、成功した場合だけ Pages アーティファクトをアップロードする (build R-006〜R-008、REQ-F-003)
- 外部アクションはコミット SHA で固定し、タグをコメントで併記する
- 静的テストを追加する

#### Commit 3: `ci(tests): add test job for ca-build-docs`

- `_tests_ca_composite-actions.yml` にビルドアクションのテストジョブを追加する
- 追加したジョブを summary ジョブに登録する

### Phase 3: 公開アクション

#### Commit 1: `feat(ca-publish-docs): add publish composite action`

- `artifact-name` (既定値 `github-pages`) の Pages アーティファクトを公開する `action.yml` を追加する (REQ-F-006)
- 成功した場合は `page_url` を出力し、失敗した場合はアクションを失敗させる (publish R-007、R-008)
- 静的テストを追加する

#### Commit 2: `ci(tests): add static check job for ca-publish-docs`

- テストワークフローに、公開アクションの静的検査ジョブを追加する
- 仕様に従い、実際のデプロイは行わない
- 実際の公開は、初回リリースで `ci-publish-docs.yml` を通して確認する

### Phase 4: ワークフローと移行

#### Commit 1: `feat(workflows): add ru-publish-docs reusable workflow`

- `ru-publish-docs.yml` を追加する (REQ-F-001)
- 入力 `working-directory`、`build-script`、`output-path`、`node-version` を受け、`page_url` を返す
- build ジョブは `contents: read` だけを持ち、環境検証、ビルド、公開判定を行う (workflow R-003、R-004)
- deploy ジョブは `pages: write` と `id-token: write` だけを持ち、チェックアウトしない (REQ-F-009)
- deploy ジョブは、ビルドが成功し、判定が「公開する」の場合だけ実行する (workflow R-005、R-009)
- 両ジョブは、処理の前に実行環境を検証する (REQ-F-010、workflow R-007)
- deploy ジョブは固定の concurrency グループに属し、実行中の公開を中断しない (workflow R-006)
- `actions.lock` を再ロックする
- arbitre、ghalint、`gh actions-lock --verify` の成功を確認し、`$/` が解決できることも確認する

#### Commit 2: `ci(publish-docs): call ru-publish-docs from ci-publish-docs`

- 着手前に、ruleset の必須チェック名を確認する
- `ci-publish-docs.yml` を `$/` の呼び出しに置き換える (REQ-F-011)
- `working-directory: aglabo.github.io` と `build-script: build:docs` を指定する
- 呼び出しジョブに `contents: read`、`pages: write`、`id-token: write` を付与する
- `v*.*.*` タグのトリガーを追加し、既存のトリガーと concurrency を維持する
- 呼び出し側は、deploy ジョブと同じ concurrency グループを使わない
- `actions.lock` を再ロックする

#### Commit 3: `docs(publish-docs): add usage examples`

- `README.md`、`README.ja.md`、`docs/reference/80-publish-docs.ja.mdx`、`index.ja.mdx` に使用例を記載する (REQ-NF-003)
- 使用例には、呼び出し側の権限と Pages 環境の設定を含める

---

## 3. Change History

<!-- SemVer: MAJOR = approach discarded, MINOR = decision criterion added,
     PATCH = clarification only. Keep frontmatter `version` equal to the newest row.
     `based-on` must cite a three-part version that exists in specifications.md.
     See docs/.deckrd/rules/deckrd-rule-document-versioning.md -->

| Date       | Version | Description                 |
| ---------- | ------- | --------------------------- |
| 2026-12-30 | 1.0.0   | Initial implementation plan |
