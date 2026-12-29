---
title: "Design Specification: Tool Workflows"
version: 1.3.1
based-on: requirements.md v1.1.0
status: Draft
---

## 1. Overview

品質ツールを実行する再利用可能ワークフローの振る舞いを定めます。
入力の既定値と記述の詳細は、`.github/workflows/ru-*.yml` を正とします (DR-16)。

## 2. Common Behavior

### 2.1 Step Chain

バイナリや設定ファイルを使うジョブは、次の順に実行します。
ジョブごとの差分は §3 に示します。

```text
target-checkout -> env-validation -> tool-install -> config-checkout
  -> resolve-config -> prepare-report -> lint-execute -> report-upload
```

| ステップ ID       | 振る舞い                                                                   |
| ----------------- | -------------------------------------------------------------------------- |
| `target-checkout` | 呼び出し元リポジトリを取得する。条件は付けない。                           |
| `env-validation`  | `ca-validate-environment` を `actions-type: read` で実行する。             |
| `tool-install`    | ツールを導入する。                                                         |
| `config-checkout` | `ca-checkout-configs` で設定リポジトリを取得する (§3.1 を参照)。           |
| `resolve-config`  | `_ca-resolve-config` で設定ファイルを 1 つ決める。                         |
| `prepare-report`  | `.github/report/` を作成する。                                             |
| `lint-execute`    | ツールを実行し、出力をレポートに保存する。終了コードはツールのものを使う。 |
| `report-upload`   | 実行ステップが失敗した場合だけ、レポートを 30 日保持でアップロードする。   |

- `target-checkout` より後のステップは `steps.<直前の ID>.outcome == 'success'` を条件にします。
- `report-upload` の条件は `failure() && steps.<実行ステップ ID>.outcome == 'failure'` です。
- 出力を `tee` に渡すステップは `PIPESTATUS[0]` で終了します。

### 2.2 Configuration Resolution

| 条件                                   | 結果                                           |
| -------------------------------------- | ---------------------------------------------- |
| 設定の入力が空でない                   | そのファイルだけを使う。存在しなければ失敗する |
| 入力が空で、ローカルのファイルがある   | ローカルのファイルを使う                       |
| 入力が空で、ローカルのファイルがない   | 設定リポジトリのファイルを使う                 |
| どの候補もない                         | `resolve-config` が失敗し、ツールは実行しない  |
| パスに `..` や空白がある、または範囲外 | `resolve-config` が失敗する                    |

## 3. Tool Behavior

### 3.1 Summary

| ジョブ             | 導入方法               | 設定の入力            | ローカル候補                      | グローバル候補                                   |
| ------------------ | ---------------------- | --------------------- | --------------------------------- | ------------------------------------------------ |
| `qa-actionlint`    | `ca-setup-tool`        | `config`              | `configs/arbitre.yaml`            | `configs/security-configs/arbitre.yaml`          |
| `qa-ghalint`       | `ca-setup-tool`        | `config`              | `configs/ghalint.yaml`            | `configs/security-configs/ghalint.yaml`          |
| `qa-actions-lock`  | `gh extension install` | なし                  | なし                              | なし                                             |
| `scan-betterleaks` | `ca-setup-tool`        | `config`              | `configs/betterleaks.toml`        | `configs/security-configs/betterleaks.toml`      |
| `scan-secretlint`  | `ca-run-secretlint`    | なし                  | なし                              | なし                                             |
| `qa-textlint`      | `ca-setup-repo`        | `textlint-config`     | `configs/textlintrc.yaml`         | `configs/global-configs/textlintrc.yaml`         |
| `qa-markdownlint`  | `ca-setup-repo`        | `markdownlint-config` | `configs/.markdownlint-cli2.yaml` | `configs/global-configs/.markdownlint-cli2.yaml` |
| `qa-cspell`        | `ca-setup-repo`        | `cspell-config`       | `.vscode/cspell.json`             | `configs/global-configs/cspell.config.json`      |

`config-checkout` は `ca-checkout-configs` を呼びます。
既定ブランチは `configs/global-configs` に取得します。
固定版タグ `v0.0.2` は `configs/security-configs` に取得します。
セキュリティツール (arbitre、ghalint、betterleaks) は固定版を、文書ツール (textlint、markdownlint、cspell) は最新版を読みます。

| ジョブ             | 実行内容                                             | レポート名            |
| ------------------ | ---------------------------------------------------- | --------------------- |
| `qa-actionlint`    | `arbitre --config-file`                              | `arbitre-report`      |
| `qa-ghalint`       | `ghalint run --config`                               | `ghalint-report`      |
| `qa-actions-lock`  | `gh actions-lock --verify --no-interactive`          | `actions-lock-report` |
| `scan-betterleaks` | `betterleaks git .` (JSON レポート、`--exit-code=1`) | `betterleaks-report`  |
| `scan-secretlint`  | `ca-run-secretlint`                                  | なし (ログのみ)       |
| `qa-textlint`      | `textlint --config --ignore-path`                    | `textlint-report`     |
| `qa-markdownlint`  | `markdownlint --config`                              | `markdownlint-report` |
| `qa-cspell`        | `cspell lint --config --dot --no-must-find-files`    | `cspell-report`       |

### 3.2 actions-lock

ステップは次の順です。

```text
target-checkout -> env-validation -> tool-install -> tool-version
  -> prepare-report -> lock-verify -> report-upload
```

- 拡張は `--pin` でバージョンを固定して導入します。
- バージョン入力は環境変数経由で渡します。シェルで式を展開しません。

### 3.3 scan-betterleaks

- `target-checkout` に `fetch-depth` を渡します。
- 設定リポジトリは `config-repo` 入力で指定します。指定したリポジトリには `v0.0.2` タグが必要です。
- 実行ステップ `scan-execute` は終了コードを出力 `status` に書き、同じ値で終了します。
- アップロードのステップ ID は `upload-report` です。条件は `failure() && steps.scan-execute.outputs.status != '0'` です。

### 3.4 scan-secretlint

- ステップは `target-checkout` と `secretlint-scan` の 2 つです。
- `pnpm-version` と `secretlint-version` を加工せずに渡します。
- betterleaks 用の入力 (`version`、`config-repo`、`config`) は参照しません。`fetch-depth` は共有します。

### 3.5 lint-documents

- `get-changed-files` は全履歴を取得し、`ca-get-changed-files` で `files` と `count` を出力します。
- lint ジョブは `get-changed-files` を `needs` にし、`count` が `'0'` の場合はスキップします。
- 対象ファイルは環境変数から `mapfile` で配列に読み込みます。
- textlint は `.textlintignore` がなければ `configs/global-configs/.textlintignore` を使います。
- cspell は `XDG_CONFIG_HOME` に `<workspace>/configs` を指定し、`configs/global-configs` を参照します。

## 4. Non-Goals

- ワークフローの出力の公開
- 書き込み権限の要求
- ツールの失敗後の継続
- 自動修正、整形、`actions.lock` の更新
- リポジトリ全体の文書 lint
- タイムアウトの入力化
- 設定リポジトリの ref の指定

## 5. Verification

変更したワークフローは、次で検証します。

| 検査                          | 確認すること                                                                     |
| ----------------------------- | -------------------------------------------------------------------------------- |
| `pnpm run lint:gha:actions`   | arbitre がエラーを出さない                                                       |
| `pnpm run lint:gha:workflows` | ghalint がエラーを出さない                                                       |
| 静的な確認 (`yq` など)        | 権限、タイムアウト、ステップ ID の一意性と順序、ゲート条件、アクションの参照タグ |

## 6. Change History

| Date       | Version | Description                                                                                                          |
| ---------- | ------- | -------------------------------------------------------------------------------------------------------------------- |
| 2026-12-01 | 1.0.0   | Consolidate actionlint, actions-lock, betterleaks, ghalint, lint-documents, secretlint documents                     |
| 2026-12-12 | 1.1.0   | qa-ghalint reads its global config from the pinned security-configs via ca-checkout-configs                          |
| 2026-12-13 | 1.2.0   | All tool workflows use ca-checkout-configs: security tools read security-configs, document tools read global-configs |
| 2026-12-19 | 1.3.0   | qa-actionlint runs arbitre v3 and reads arbitre.yaml from security-configs v0.0.2                                    |
| 2026-12-29 | 1.3.1   | Correct the pinned security-configs tag to v0.0.2                                                                    |
