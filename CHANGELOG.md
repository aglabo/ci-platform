---
title: "ci-platform Change Log"
version: "0.11.0"
date: 2026-12-30
tags:
  - release
  - reusable-workflows
  - ci-platform
summary: >
  v0.11.0 fixes how the security configs are checked out, updates the default
  arbitre and secretlint versions, and improves the runner scripts.
---

<!-- textlint-disable
  ja-technical-writing/sentence-length,
  ja-technical-writing/max-comma
  -->

## 0.11.0 - 2026-12-30

### Overview

This release fixes how the security configs are checked out, updates the default
arbitre and secretlint versions, and improves the runner scripts.

### Changed

#### Reusable Workflows

- `ru-qa-actionlint.yml`: Updated the default arbitre version to 3.2.0 (#271).
- `ru-scan-secrets.yml`: Updated the default secretlint version to 15.5.0
  (#271, #272).

#### Composite Actions

- `ca-run-secretlint`: Updated the default secretlint version to 15.5.0 (#272).

#### Development

- Runners: Added `--gitbash` and integration test support to ShellSpec
  execution, unified config discovery, and added a temporary file library (#271).
- Scripts: `scripts/libs` now links to `runners/libs`, so both share one set of
  libraries (#271).
- Dependabot: Restricted to security updates; Renovate handles version updates
  (#271).
- `ci-publish-docs.yml`: Deploys the site only from `vX.Y.Z` tags on `main`
  (#275).

### Fixed

- `ca-checkout-configs`: Checks out versions by full tag ref, uses the default
  branch for the caller's own repository when no version is given, and reports
  missing tags clearly (#273).
- `ca-validate-environment`: Fixed version detection for long `--version` output
  (#271).

### Documentation

- Recommended referencing ci-platform by full version tags (`vX.Y.Z`) (#274).
- Added design documents for the docs publishing workflow (#275).

---

## 0.10.0 - 2026-12-19

### Overview

This release migrates GitHub Actions linting from jactionlint to arbitre,
upgrades betterleaks to v2, and syncs the runner scripts from the template.

**Breaking change:** `ru-qa-actionlint.yml` now reads `arbitre.yaml`, and a
`config-repo` for `ru-scan-secrets.yml` needs a `v0.0.2` tag with a betterleaks
v2 config.

### Changed

#### Reusable Workflows

- `ru-qa-actionlint.yml`: Migrated from jactionlint to arbitre v3.1.0. The config
  file is now `arbitre.yaml` and the report artifact is `arbitre-report` (#267).
- `ru-scan-secrets.yml`: Upgraded betterleaks to v2.0.3. It now scans merge
  commits and redacts detected values. Configs in v1 format fail to load (#265).

#### Development

- Runners: Synced from the template. `run-actionlint.sh` runs arbitre, and all
  lint and scan runners require a config file, exiting with 78 when none is found
  (#268).
- `run-betterleaks.sh`: Changed how staged changes (`--staged`) and outgoing
  commits (`--outgoing`) are scanned (#268).
- `lefthook.yml`: Enabled the betterleaks hooks in `pre-commit`, `pre-push`, and
  `prepare-commit-msg` (#268).

---

## 0.9.4 - 2026-12-12

### Overview

This release unifies how the reusable workflows check out their tool
configurations, using `ca-checkout-configs`. It also adds `bump-version.sh` and a
declarative argument parser library.

### Added

#### Scripts

- `bump-version.sh`: Added a script that sets the version in `package.json` and in
  the `# @version` header comments of the composite actions and reusable
  workflows. It accepts an `X.Y.Z` version and supports `--dry-run`.
- `args.lib.sh`: Added a declarative argument parser library with `-h`/`--help`,
  `--name value`, and `--name=value` support.

### Changed

#### Reusable Workflows

- `ru-qa-actionlint.yml`, `ru-qa-ghalint.yml`, and `ru-scan-secrets.yml`: Changed
  to check out the jactionlint, ghalint, and betterleaks configurations from the
  pinned `security-configs` repository via `ca-checkout-configs`, and updated the
  config paths and input descriptions.
- `ru-lint-documents.yml`: Changed to check out the textlint, markdownlint, and
  cspell configurations via `ca-checkout-configs`, and moved the config and ignore
  paths to `configs/global-configs/`.
- `ru-qa-actionlint.yml`: Updated the default jactionlint `version` from 2.7.0 to
  2.7.1.
- `ru-lint-documents.yml`: Updated the default `doc-tools-version` from v0.3.0 to
  v0.3.1.
- `ru-scan-secrets.yml`: A repository specified by `config-repo` now needs a
  `v0.0.1` tag, from which the betterleaks config is read.

#### Documentation

- Developer guide, references, and specifications: Updated to describe the unified
  config checkout and resolution.

---

## 0.9.3 - 2026-12-07

### Overview

This release fixes `ca-run-secretlint` so that it installs the latest pnpm when the
repository has no `package.json`. The developer guide now describes the `-pre` tag
and relock steps of the release procedure.

### Fixed

#### Composite Actions

- `ca-run-secretlint`: Fixed `setup-pnpm` failing in repositories without
  `package.json`. The pnpm version is now resolved in this order: the
  `pnpm-version` input, `latest` when `package.json` is missing, and otherwise an
  empty value so that the `packageManager` field applies (#235).

#### Tests

- `ca-run-secretlint` unit tests: Updated T-RSL-ACT-12 and added T-RSL-ACT-15 to
  T-RSL-ACT-18, which cover the input priority, the `hashFiles` detection, the
  `latest` fallback, and the empty default.
- `_tests_ca_composite-actions.yml`: Added the `test-run-secretlint` job and
  included its result in the summary.

### Changed

#### Documentation

- `developer-guide/06-versioning-and-release.ja.mdx`: Added the steps to create a
  `-pre` tag on the implementation commit and to relock `actions.lock` against it.
  Also added the merge and `.github/actions` diff check before the release tag, and
  renumbered the steps to 12 (#231).

---

## 0.9.2 - 2026-12-01

### Overview

This release updates the default tool versions of `ca-run-secretlint`,
`ru-qa-actionlint`, and `ru-scan-secrets`.

### Changed

#### Composite Actions

- `ca-run-secretlint`: Updated the default `secretlint-version` from 14.0.1 to
  14.1.0.

#### Reusable Workflows

- `ru-qa-actionlint.yml`: Updated the default jactionlint `version` from 2.6.0 to
  2.7.0.
- `ru-scan-secrets.yml`: Updated the default betterleaks `version` from 1.10.0 to
  1.10.1 and the default `secretlint-version` from 14.0.1 to 14.1.0.

#### Documentation

- `reference/60-scan-secrets.ja.mdx`: Updated the betterleaks and secretlint default
  versions.

---

## 0.9.0 - 2026-11-28

### Overview

This release adds a cspell document QA job to the `ru-lint-documents` reusable
workflow. The documentation site now describes secret scanning with
`ru-scan-secrets`, which uses betterleaks and secretlint.

### Added

#### Reusable Workflows

- `ru-lint-documents.yml`: Added the optional `cspell-config` input and the
  `qa-cspell` job. The job resolves the local or global cspell configuration, runs
  spell checks on the changed files, and uploads the cspell report as an artifact
  on failure.

#### Documentation

- `reference/60-scan-secrets.ja.mdx`: Added the `ru-scan-secrets` workflow
  reference, which covers the betterleaks and secretlint inputs, the parallel jobs,
  configuration resolution, path constraints, and timeouts.

### Changed

#### Reusable Workflows

- `ru-lint-documents.yml`: Updated the workflow and input descriptions.

#### Documentation

- `developer-guide/00-overview.ja.mdx`: Replaced the betterleaks workflow with
  `ru-scan-secrets`.
- `developer-guide/03-architecture.ja.mdx`: Updated the secret scanning diagrams
  and documented the betterleaks and secretlint integration.
- `developer-guide/04-design-principles.ja.mdx`: Updated the responsibilities of
  the secret scanning workflow.
- `developer-guide/05-security-model.ja.mdx`: Documented history scanning by
  betterleaks and file scanning by secretlint, including the commit history depth
  and the secret scanning coverage.
- `reference/index.ja.mdx`: Updated the secret scanning workflow entries.
- `user-guide/00-platform-overview.ja.mdx`: Updated the architecture diagrams and
  documented `ru-scan-secrets` and the configuration precedence.
- `user-guide/01-how-to-use.ja.mdx`: Documented secret scanning and the
  configuration defaults.

#### Development

- `.vscode/cspell/dicts/project.dic`: Added `rhysd` and `Diátaxis`.
- `configs/textlintrc.yaml`: Converted `no-mix-dearu-desumasu` to block-style YAML
  and removed the quotes from the `preferInHeader`, `preferInBody`, and
  `preferInList` keys.

### Removed

#### Documentation

- `reference/60-scan-betterleaks.ja.mdx`: Removed the obsolete betterleaks workflow
  reference.

---

## 0.8.1 - 2026-11-19

### Overview

This release updates `gh actions-lock` to 0.5.0 and makes `actions.lock` compatible with 0.5.0.

### Changed

#### GitHub Actions

- `ci-publish-docs.yml`: Updated `gh actions-lock` to 0.5.0 and made `actions.lock`
  compatible with 0.5.0.

## 0.8.0 - 2026-11-19

### Overview

This release makes the reusable workflows resolve their tool configurations through
the `_ca-resolve-config` composite action. Each workflow now prefers the caller's
local configuration and falls back to the global one.

Path validation is shared through a new `validate_path` function in
`_libs/path.lib.sh`, which also rejects symlinks that resolve outside the root and
paths that contain whitespace. All composite actions, the package version, and the
reusable workflows are aligned to v0.8.0.

### Added

#### Composite Actions

- `_libs/path.lib.sh`: Added `validate_path`, which makes a value absolute under a
  root and prints the unresolved path. It rejects empty values, `..` segments,
  whitespace, paths not strictly inside the root, and paths whose realpath falls
  outside the realpath of the root. Includes ShellSpec unit tests
  (T-PA-VP-0101..0502).

### Changed

#### Composite Actions

- `_ca-resolve-config`: Delegated path validation to `validate_path` and removed
  `_rc_abs` and the inline `..` and `GITHUB_WORKSPACE` checks from `_rc_resolve`.
  Paths that contain whitespace are now rejected.
- `_ca-resolve-config` tests: Added unit tests for symlinks inside the workspace,
  symlinks that resolve outside it, prefix-sibling and dangling symlinks, and
  paths with whitespace (T-RC-RC-0106..0107, 0208..0213, 0306..0308). Added
  functional tests for whitespace in `INPUT_CONFIG`, `INPUT_LOCAL_CONFIG`, and
  `INPUT_GLOBAL_CONFIG` (T-RC-05-01..03).
- `ca-setup-repo`: Added the copyright and MIT license header to `action.yml`.

#### Reusable Workflows

- `ru-lint-documents.yml`: Resolves the textlint and markdownlint configurations,
  updated the configuration defaults, and gates report preparation on a
  successful resolution.
- `ru-qa-actionlint.yml`, `ru-qa-ghalint.yml`: Added a local configuration fallback
  for jactionlint and ghalint.
- `ru-scan-secrets.yml`: Resolves the betterleaks configuration and updated report
  preparation.

#### GitHub Actions

- `_tests_ca_composite-actions.yml`: Switched the `ca-setup-tool` test from
  actionlint to jactionlint 2.6.0.
- `.github/workflows/actions.lock`: Updated the ci-platform references to
  v0.8.0-pre with a pinned SHA, added the pinned `actions/checkout` and
  `actions/setup-node`, and removed the unused `pnpm/action-setup`.
- `ci-publish-docs.yml`, `ru-*.yml`: Updated the ci-platform composite action
  references to v0.8.0-pre.

#### Development

- `.vscode/settings.json`: Enabled Markdown validation and fixed the indentation
  and trailing comma.
- `.vscode/cspell/dicts/test-id.dic`: Added `ACMR`.

#### Documentation

- `docs/.deckrd/README.md`: Replaced the `notes/` section with the directory layout
  and simplified the design chain description.
- Deckrd: Added documents for `resolve-config`, `run-secretlint`,
  `validate-environment`, `actions-lock`, `lint-documents`, and `secretlint`.
  Integrated `resolve-config` into the actionlint, betterleaks, and ghalint
  documents, and updated the existing requirements, specifications,
  implementation plans, and tasks.

---

## 0.7.1 - 2026-11-19

### Overview

This patch release pins the external action used by `ca-run-secretlint` to a commit
SHA. The ci-platform action references in the workflows stay at v0.7.0.
All composite actions and the package version are aligned to v0.7.1.

### Changed

#### GitHub Actions

- `ca-run-secretlint`: Pinned `pnpm/action-setup` to commit SHA
  `73e46992e05b19abd31f2f3c20e0e7370d762115` (v6.1.1).
- `ca-setup-repo`: External actions remain tag references in this release.
- `ru-*.yml`, `ci-publish-docs.yml`: The ci-platform composite action references
  remain at v0.7.0 in this release. They will move to v0.7.1 after the tag is created.
- `.github/dependabot.yml`: Added the composite actions directory
  (`/.github/actions/*`) to the github-actions update targets.
- `_tests_ca_composite-actions.yml`: Updated the explicit pnpm version from 12.15.0
  to 12.21.0 to match `packageManager` in `package.json`.

### Release

- `package.json`: Bumped the version from 0.7.0 to 0.7.1.
- Composite actions: Updated the `# @version` header from 0.7.0 to 0.7.1 in
  `_ca-filter-files`, `_ca-resolve-sha`, `ca-get-changed-files`,
  `ca-run-secretlint`, `ca-setup-repo`, `ca-setup-tool`, and
  `ca-validate-environment`.

---

## 0.7.0 - 2026-11-19

### Overview

This release adds a secretlint composite action and a secretlint scan to the
secret scanning workflow. `ru-scan-betterleaks.yml` is renamed to
`ru-scan-secrets.yml` because it now scans with both betterleaks and secretlint.

`ca-setup-repo` no longer sets default Node.js and pnpm versions. A new
`scripts/bump-version.sh` unifies the ci-platform version references, and all
composite actions and reusable workflows are aligned to v0.7.0.

### Added

#### Composite Actions

- `ca-run-secretlint`: Added an action that runs `pnpm dlx secretlint@<version>`
  after setting up pnpm. The version must be X.Y.Z with major version 14 or
  later. Includes ShellSpec unit and functional tests.

#### Reusable Workflows

- `ru-scan-secrets.yml`: Added the `scan-secretlint` job, and the
  `secretlint-version` (default `14.0.1`) and `pnpm-version` (default empty) inputs.
- `ru-lint-documents.yml`: Added the `pnpm-version` input (default empty), passed
  to `ca-setup-repo`.

#### CI Workflows

- `_tests_ru_reusable-workflows.yml`: Added a test runner workflow for
  `ru-scan-secrets.yml`.
- `_tests_ca_composite-actions.yml`: Added a job that runs `ca-setup-repo` with
  explicit Node.js and pnpm versions.

#### Development

- `scripts/bump-version.sh`: Added a script that updates `package.json`, the
  `# @version` headers, and `uses: aglabo/ci-platform/...@vX.Y.Z` references at
  once. Supports `--dry-run`. `.github/workflows/actions.lock` is not updated;
  run `gh actions-lock` separately.
- `runners/run-betterleaks.sh`: Added a betterleaks runner that resolves local and
  global configuration, and supports staged changes, directories, and files. It
  exits with code 78 when the configuration is missing.
- `scripts/prepare-commit-msg.sh`: Added `fable` model support and changed the
  default AI model to `opus`.

### Changed

#### GitHub Actions

- `ru-scan-betterleaks.yml` is renamed to `ru-scan-secrets.yml`, and the workflow
  name is now "Reusable: Scan Secrets". Update callers that reference the old name.
- `ci-scan-secrets.yml`: Renamed the job to `scan-secrets` and changed it to call
  `ru-scan-secrets.yml`.
- `ca-setup-repo`: Removed the default values of `node-version` and `pnpm-version`.
  When omitted, the version is resolved by the caller.
- `ru-qa-actionlint.yml`: Updated the default jactionlint version from 2.5.0 to 2.6.0.
- Added the `# @version : 0.7.0` header to all composite actions and `ru-*.yml`
  reusable workflows, and updated the ci-platform action references to v0.7.0,
  including `ca-validate-environment` in `ci-publish-docs.yml`.
- `ci-docs-qa.yml`: Passes `pnpm-version: "12.21.0"` to `ru-lint-documents.yml`.
- `.github/workflows/actions.lock`: Updated the locks for the renamed and new workflows.

#### Development

- Updated pnpm from 12.15.0 to 12.21.0, and reorganized the `package.json` scripts
  (ShellSpec scripts per test tier, secret scanning with betterleaks and secretlint).
- `lefthook.yml`: Runs betterleaks through `runners/run-betterleaks.sh` and
  simplified the secretlint command.
- `runners/run-shfmt.sh`: Added `--apply-ignore` so that `.editorconfig` ignore
  rules apply to explicit files.
- `runners/run-shellcheck.sh`: Resolves local and global ShellCheck configuration.
- `runners/`: Normalized script headers and formatting.
- `.claude/agents/commit-message-generator.md`: Rewrote the rules (v0.10.0).
- `.editorconfig`, `.gitignore`, `dprint.jsonc`, `.textlintignore`, and the
  textlint, markdownlint, betterleaks, cliff, and commitlint configurations:
  Cleaned up headers, exclude patterns, and rules.
- `_libs/error.lib.sh`: Scoped the SC2034 suppressions to each shared constant.

#### Documentation

- `CLAUDE.md`: Expanded the project structure, tool list, and command reference,
  and replaced `ru-scan-betterleaks` with `ru-scan-secrets`.
- `README.md`, `README.ja.md`: Replaced `ru-scan-betterleaks.yml` with
  `ru-scan-secrets.yml` in the reusable workflow list.
- `.claude/rules`: Added the command execution rule and updated the Deckrd rules index.
- Deckrd: Refined the get-changed-files decision records (v2.2.1), and updated the
  setup-tool-repo documents and added the `ca-run-secretlint` module definition.
- Documentation site: Updated the `ca-setup-repo` reference and user guide for the
  new version defaults. Documented immutable releases and version tag protection
  in the developer and user guides.

### Removed

- `configs/jactionlint.yaml`, `configs/ghalint.yaml`, `configs/secretlint.config.yaml`:
  Removed the obsolete configurations. Use the global configuration.
- `configs/shellcheckrc`: Removed the SC2329, SC2034, and SC2016 suppressions.

---

## 0.6.1 - 2026-11-08

### Overview

This release updates the action references and tool versions used by the
reusable workflows.

The v0.6.0 reusable workflows still call the v0.5.0 composite actions.
v0.6.0 is an immutable release and cannot be changed, so this release ships
the updated references.

### Added

#### Reusable Workflows

- `ru-scan-betterleaks.yml`: Added the `config` input to set the path of the
  betterleaks configuration file. The default is
  `./global/configs/betterleaks.toml`, the same path as before.

### Changed

#### GitHub Actions

- Updated ci-platform composite action references in the reusable workflows
  from v0.5.0 to v0.6.0.
- Updated `pnpm/action-setup` from v6.1.0 to v6.1.1 in `ca-setup-repo` and
  `ci-publish-docs.yml`.
- `ru-scan-betterleaks.yml`: Updated the default betterleaks version from 1.9.0
  to 1.10.0. Set `version: "1.9.0"` to keep the previous version.
- `ru-scan-betterleaks.yml`: Later steps now run only when the checkout succeeds.
- `.github/workflows/actions.lock`: Updated the locks for the new action versions.

#### Development

- `runners/`: Moved diagnostic output from the helper scripts to the entry-point
  scripts.

#### Documentation

- `README.md`, `README.ja.md`: Updated usage examples to v0.6.1.
- Added the action and workflow reference section and the v0.6.0 versioned docs
  to the documentation site.

---

## 0.6.0 - 2026-11-03

### Overview

This release adds reusable workflows for document linting and action lock
verification, and adds a documents QA workflow.

Lint and secret-scan workflows now use the shared configurations from
aglabo/global-configs by default. CI workflows call the local reusable
workflows, and Dependabot now checks GitHub Actions updates.

### Added

#### Reusable Workflows

- `ru-lint-documents.yml`: Added textlint and markdownlint checks for changed
  Markdown files, with failure reports.
- `ru-qa-actions-lock.yml`: Added action lock verification that uploads a report
  on failure.

#### CI Workflows

- `ci-docs-qa.yml`: Added a documents QA workflow. Its `workflow_dispatch` event
  accepts a `commit-count` input (default `1`), which must be an integer from 1 to 1000.

#### Repository Configuration

- `.github/dependabot.yml`: Added daily GitHub Actions update checks with a
  7-day cooldown.

### Changed

#### GitHub Actions

- `ru-qa-actionlint.yml`, `ru-qa-ghalint.yml`, `ru-scan-betterleaks.yml`: Changed
  the default configuration to the shared aglabo/global-configs settings.
- `ci-scan-secrets.yml`, `ci-workflows-qa.yml`: Changed to call the local
  reusable workflows instead of the published ci-platform workflows.
- `ci-workflows-qa.yml`: Added action lock verification.
- Updated ci-platform workflow references from v0.4.1 to v0.5.0.
- `.github/workflows/actions.lock`: Added locks for the actions used by the new
  workflows and their reusable workflow dependencies.

#### Documentation

- `README.md`, `README.ja.md`: Added `ru-lint-documents.yml` and
  `ru-qa-actions-lock.yml` to the reusable workflow list, and documented that the
  lint workflows use aglabo/global-configs settings by default.

---

## 0.5.0 - 2026-11-02

### Overview

This release adds actions for listing changed files and filtering file lists,
and introduces shared libraries for GitHub Actions scripts.

It also standardizes lint runner configuration lookup, records workflow action
versions in a lockfile, and expands action and CI test coverage.

### Added

#### Composite Actions

- `ca-get-changed-files`: Added an action to list changed files and expose the
  results for use by later workflow steps.
- `filter-files`: Added a script and composite action to filter file lists with
  ordered patterns.

#### Shared Libraries

- Added shared error reporting and byte-limit validation for GitHub Actions scripts.
- Added shared constants for input-size and changed-file limits.
- Added shared output-path validation.

### Fixed

- Lint runners now prefer repository configuration files and report missing
  configuration files consistently.
- `run-shellcheck.sh`: Excluded ShellSpec files from directory scans and explicit
  file selections.
- `run-shfmt.sh`: Applied ignore rules to explicit targets.
- ShellSpec execution now resolves multiple spec-file and glob arguments in order.

### Changed

#### GitHub Actions

- Added `.github/workflows/actions.lock` to record each workflow's action refs,
  commit IDs, and repository identities.
- Updated workflow and setup-action references to version tags.
- Configured `ghalint` and `jactionlint` to allow selected version tags.

#### Development Environment

- Standardized global lint configuration lookup and diagnostics across runners.
- Added separate workflow-lint and Git history secret-scan commands.
- Configured workspace ShellCheck settings and updated development and CI instructions.

#### Tests and Documentation

- Added action configuration, functional, and validation edge-case tests for
  changed-file listing and file filtering.
- Expanded CI coverage for push and pull request events, pattern matching, and failures.
- Updated design documents, implementation plans, and developer guides for the
  new actions, shared libraries, and lint configuration.
- Standardized shell test headers and removed obsolete runner and setup-script tests.

---

## 0.4.1 - 2026-10-27

### Overview

This release updates tool versions used by workflows and composite actions.

### Changed

#### GitHub Actions

- Updated the default Node.js version from 22 to 24 in `ca-setup-repo`.
- Updated the default pnpm version from 11.22.0 to 12.15.0 in `ca-setup-repo`.
- Updated ghalint from 1.5.6 to 1.5.7 in `ru-qa-ghalint.yml`.
- Updated jactionlint from 2.2.0 to 2.3.0 in `ru-qa-actionlint.yml`.

## 0.4.0 - 2026-10-15

### Overview

This release switches workflow linting to jactionlint, improves CI concurrency control,
and adds WSL support to the ShellSpec runner.

It also fixes runner path resolution and updates development tools and setup scripts.

---

### Added

#### Development Tooling

- Added a jactionlint runner with argument forwarding and configuration lookup.
- Added WSL delegation for ShellSpec execution on Windows.
- Added CODEOWNERS with `@atsushifx` as the owner of all files.

---

### Fixed

- Fixed project root lookup to use the runner library location.
- Normalized leading `./` in file filters.
- Excluded `node_modules` from ShellCheck directory scans.
- Fixed markdownlint configuration and textlint cache paths.
- Added a `~/.config` fallback when `XDG_CONFIG_HOME` is unset.
- Fixed setup failure handling and dependency installation for AGLa tools.

---

### Changed

#### GitHub Actions

- `ru-qa-actionlint.yml`: Replaced actionlint with jactionlint 2.2.0.
- Changed the default lint configuration to `./shared/configs/jactionlint.yaml`
  and the report name to `jactionlint-report`.
- Passed action inputs and lint configuration paths through environment variables.
- Updated pinned workflow and composite action references.
- Added concurrency control to QA, secret scanning, and composite action tests.
- Limited documentation deployment cancellation to pull request runs.
- Set Bash as the default run shell in updated workflows.
- Updated `actions/setup-node` to v7.1.0 and pinned `actions/upload-artifact` to v7.0.2.
- Updated the default betterleaks version to 1.9.0.

#### Development Environment

- Updated pnpm to 12.11.2 and refreshed dependencies.
- Updated the dprint JSON, Markdown, and TOML plugins.
- Changed `check:dprint` to list differing files and added `check:dprint:diff`.
- Reduced ShellSpec parallel jobs from 16 to 4 and simplified its options.
- Updated textlint and markdownlint rules and exclusions.
- Improved Git hook argument handling and changed the default AI model to `gpt-6-luna`.
- Added Lefthook installation checks and improved development setup.
- Cleaned up configuration comments and obsolete test helpers.

---

### Notes

- `ru-qa-actionlint.yml` keeps its filename but now runs jactionlint.
  Review custom configuration files and explicit tool version settings before upgrading.
- Update downstream report references to `jactionlint-report`.
- Use `check:dprint:diff` where a formatting check is required.

---

## 0.3.5 - 2026-09-18

### Overview

This release closes every outstanding Dependabot alert on the documentation site.

It also unifies the pnpm and Node.js version requirements across the repository
and switches `.gitignore` to an allowlist. On the documentation side,
textlint gains MDX support.

No changes were made to composite action or reusable workflow interfaces.
The `on`/`inputs`/`outputs` keys of every `action.yml` and `ru-*.yml` are identical to v0.3.4;
callers require no changes.

Note that the default value of the `pnpm-version` input of `ca-setup-repo` was changed
from `"10"` to `"11.22.0"`. Consumers that do not set this input explicitly will run pnpm 11.22.0.

---

### Added

#### Documentation Tooling

- `textlint`: Enabled the MDX plugin, allowing `.mdx` files to be linted.
- `run-textlint.sh`: Enabled caching, stored at `.cache/textlint/textlintCache`.

---

### Fixed

- Updated all vulnerable dependencies in the documentation site and closed the
  Dependabot alerts: `joi` (18.2.9), `react`/`react-dom` (19.3.0), `nanoid` (3.3.18),
  `js-yaml`, and `fast-uri`.

---

### Changed

#### GitHub Actions

- `ca-setup-repo`: Changed the default of the `pnpm-version` input from `"10"` to `"11.22.0"`.
- Bumped `pnpm/action-setup` from v6.0.10 to v6.1.0.
- Bumped `actions/deploy-pages` from v5.0.0 to v5.0.1.
- Pinned reusable workflow and composite action refs to the v0.3.4 commit (`d49d965`).
- `ci-publish-docs.yml`: Dropped the explicit pnpm version and delegated it to
  the `packageManager` field in `package.json`.

#### Development Environment

- `package.json`: Added `packageManager: pnpm@12.4.2` and `engines` of `node >=24` / `pnpm >=12`.
- `aglabo.github.io/package.json`: Aligned to the same pnpm 12.4.2 and Node.js 24 requirements.
- Switched `.gitignore` to an allowlist: everything is ignored by default and
  repository content is allowed explicitly.
- `.claude/.gitignore`: Narrowed the `.git*` exception to `.gitignore` only.
- `aglabo.github.io/.gitignore`: Added the `versioned_sidebars` directory to tracked paths.
- `dprint`: Migrated the TypeScript, JSON, Markdown, YAML, and TOML plugins to npm packages,
  and bumped the JSON and Markdown plugins to 0.24.0 and the TOML plugin to 0.8.0.
- `.editorconfig`: Moved shell and PowerShell formatting rules into dedicated sections
  and removed duplicate shfmt settings.
- `lefthook.yml`: Changed the `prepare-commit-msg` model from `gpt-5.4-mini` to `gpt-5.6-luna`.

#### Documentation

- Updated the documented default pnpm version to `11.22.0` across the user guide
  and the `docs/.deckrd/` design documents.
- Standardized punctuation and parenthesis notation, and normalized nested list indentation.

---

### Notes

- This release contains no composite action or reusable workflow interface changes.
  The only edits to those files are pinned-SHA bumps and the `ca-setup-repo`
  `pnpm-version` default change.
- The `.gitignore` allowlist migration, the `engines` additions, and the `.editorconfig`
  reorganization are repository-internal development tooling and are outside
  the versioned public surface.

---

## 0.3.4 - 2026-08-09

### Overview

This release adds MDX support to the documentation formatting toolchain,
fixes vulnerable dependencies in the documentation site,
and standardizes development environment configuration, runner scripts, and the setup script.

No changes were made to composite action or reusable workflow interfaces.
The `on`/`inputs`/`outputs` blocks of every `action.yml` and `ru-*.yml` are identical to v0.3.3;
the only edits to those files are pinned-SHA bumps. Callers require no changes.

Note that `actions/setup-node` was bumped to v7.0.0 (major) inside `ca-setup-repo`.
The inputs this action uses (`node-version`, `cache`, `cache-dependency-path`) are unaffected
by the v7 breaking changes, but consumers of `ca-setup-repo` will run the v7 series.

---

### Added

#### Documentation Tooling

- `dprint`: Added `.mdx` file formatting support.
- `markdownlint`: Added support for the nested `siblings_only` option and MDX emphasis handling.
- VS Code: Added markdown formatting settings for `.mdx` files.

---

### Fixed

- `dprint`: Corrected a typo in the markdown associations key that prevented
  the intended file patterns from being matched.
- Updated vulnerable dependencies in the documentation site.

---

### Changed

#### Documentation

- Migrated the Docusaurus site to `aglabo.github.io`.
- Unified documentation style across all documents.

#### Development Environment

- Standardized development environment configs, runner scripts, and `setup-dev-env.sh`.
- Renamed `commitlint.config.cjs` → `commitlint.config.mjs`.
- Relocated runner lib tests to `runners/libs/__tests__/`.
- Removed obsolete PowerShell setup scripts: `install-dev-tools.ps1`, `install-doc-tools.ps1`,
  `libs/AgInstaller.ps1`, and `common/init.ps1`.
- Removed the superseded `scripts/run-specs.sh` and `scripts/lint-actionlint.sh`.

---

### Notes

- Changes under `.github/actions/**/scripts/` in this release are `shfmt` formatting only
  (redirection spacing, `case` indentation, statement separation) with no behavioral change.
- The removed PowerShell scripts and the reworked `runners/` scripts are repository-internal
  development tooling and are outside the versioned public surface.

---

## 0.3.3 - 2026-06-28

### Overview

This release normalizes input parameter names across reusable workflows for consistency.

**Breaking change:** Reusable workflow input parameter names have changed.
Callers passing the old parameter names must update them.

---

### Breaking Changes

- `ru-qa-actionlint.yml`: Renamed inputs `actionlint-version` → `version`,
  `config-file` → `config`.
- `ru-qa-ghalint.yml`: Renamed inputs `ghalint-version` → `version`,
  `config-file` → `config`.
- `ru-scan-betterleaks.yml`: Renamed input `betterleaks-version` → `version`.

**Policy note:** Under the backward compatibility policy, an input rename is a breaking change
and warrants a MAJOR bump. This release was published as a PATCH tag before that policy was
applied consistently. The tag is left as-is for reproducibility; callers pinned to v0.3.2
or earlier are unaffected.

Migration: update `with:` keys in caller workflows.

```yaml
# Before (v0.3.2)
uses: aglabo/ci-platform/.github/workflows/ru-qa-actionlint.yml@v0.3.2
with:
  actionlint-version: "1.7.7"
  config-file: ./configs/actionlint.yaml

# After (v0.3.3)
uses: aglabo/ci-platform/.github/workflows/ru-qa-actionlint.yml@v0.3.3
with:
  version: "1.7.7"
  config: ./configs/actionlint.yaml
```

---

## 0.3.2 - 2026-06-24

### Overview

This release extends `ca-get-changed-files` with event-aware SHA resolution,
adding `pull_request` support alongside `push`, and updates GitHub Actions dependencies
across all workflows.

The `before-sha`/`after-sha` inputs shipped in v0.3.1; this release implements the
resolution logic behind them.

---

### Added

#### Composite Actions

- `ca-get-changed-files`: Added `pull_request` event support.
  A `resolve-sha` step now derives base/head SHAs for pull request events,
  and the `before-sha`/`after-sha` inputs default to empty.
- `ca-get-changed-files`: `resolve_sha_for_event` now honors explicitly supplied
  `before-sha`/`after-sha` values, taking precedence over event-derived SHAs.
  Supplying only one of the pair is rejected with an error.

---

### Fixed

- `ca-get-changed-files`: Added `push` event SHA resolution via `GITHUB_BEFORE_SHA`/
  `GITHUB_AFTER_SHA`. Events other than `push` and `pull_request` are now explicitly
  rejected instead of silently passing through unresolved values.
- Fixed the `ca-validate-environment` action reference in reusable workflows.

---

### Changed

#### Dependencies

- `actions/checkout`: v6.0.2/v6.0.3 → v7.0.0.
- `pnpm/action-setup`: v4.2.0 → v6.0.9.
- `actions/setup-node`: v6.2.0 → v6.4.0.
- Updated pinned self-reference SHAs to the v0.3.2 commit hash across all workflows.

---

## 0.3.1 - 2026-06-22

### Overview

This release adds `ca-get-changed-files`, a composite action that detects changed files
between before/after commits in push events.

It supports glob pattern filtering and outputs the changed file list and count,
enabling downstream jobs and steps to use them for conditional branching or file processing.

---

### Added

#### Composite Actions

- `ca-get-changed-files`: Detects changed files between commits in push events.
  Accepts an optional `pattern` input for glob filtering, and exposes `before-sha`/`after-sha`
  inputs to override the default commit SHAs (`github.event.before`/`github.sha`).
  Outputs `files` (newline-separated paths) and `count` (number of changed files).
  Requires `actions/checkout` with `fetch-depth: 0`.

---

### Notes

- `ca-get-changed-files` behavior is verified by integration tests covering
  no-pattern, pattern-match, and pattern-no-match scenarios.

---

## 0.3.0 - 2026-06-21

### Overview

This release standardizes naming conventions across composite actions and reusable workflows,
adds a new `ca-setup-repo` composite action, and introduces a Docusaurus-based documentation site.

All caller workflows now reference reusable workflows and composite actions via pinned external
repository SHA instead of local paths.

**Breaking change:** Composite action directory names have changed. Update external references
from `validate-environment`, `setup-tool`, and `setup-tool-repo` to `ca-validate-environment`,
`ca-setup-tool`, and `ca-setup-repo`.

---

### Added

#### Composite Actions

- `ca-setup-repo`: Checks out an external repository, installs dependencies via pnpm,
  and adds its `bin/` directory to `GITHUB_PATH`.
  Includes input validation, duplicate-checkout detection via `.repo` marker files,
  and atomic locking to prevent race conditions.

#### CI / Workflows

- `ci-publish-docs.yml`: Builds the Docusaurus site and deploys it to GitHub Pages.
  Replaces the removed `static.yml`.
- `_tests_ca_composite-actions.yml`: Added test jobs for `ca-setup-tool` and `ca-setup-repo`.

#### Documentation

- Docusaurus versioning configured for v0.3.0 as the default stable version.
- Developer Guide: overview, core philosophy, gate pattern, architecture, design principles,
  security model, and versioning/release policy.
- User Guide: platform overview, how-to-use, validate-environment reference, quickstart,
  basic scenarios, troubleshooting, and feedback.

---

### Changed

#### Naming Conventions

- Renamed `validate-environment` → `ca-validate-environment`.
- Renamed `setup-tool` → `ca-setup-tool`.
- Renamed `setup-tool-repo` → `ca-setup-repo`.
- Renamed reusable workflows with `ru-` prefix:
  - `ci-qa-actionlint.yml` → `ru-qa-actionlint.yml`
  - `ci-qa-ghalint.yml` → `ru-qa-ghalint.yml`
  - `ci-scan-betterleaks.yml` → `ru-scan-betterleaks.yml`

#### Workflow References

- All caller workflows now use pinned external repository SHA references
  (`aglabo/ci-platform@<sha>`) instead of local paths.

---

### Improved

- Replaced `rg --files` with `fd -tf` for file enumeration in runner libs.
- Replaced loop-based executable validation in `ca-setup-repo` with `find` + `grep`
  for better reliability and space-safe path handling.
- Updated website dependencies: Node.js engine requirement raised to `>=22.0`,
  pnpm `>=10.0` added.

---

### Notes

- `_tests_ca_composite-actions.yml` keeps local path references intentionally
  to test composite actions within the same repository.

---

## 0.2.1 - 2026-06-13

### Overview

Patch release restoring local workflow references that were prematurely changed to
external pins in v0.2.0. Also updates pinned action SHAs to the v0.2.1 commit hash.

---

### Fixed

- Reverted reusable workflow references in `ci-scan-secrets.yml` and `ci-workflows-qa.yml`
  back to local paths after premature external pinning.
- Restored `build` job in `ci-publish-docs.yml` that was accidentally removed.

### Changed

- Updated pinned SHA references for `validate-environment` and `setup-tool` actions
  to v0.2.1 commit hash across `ci-qa-ghalint.yml` and `ci-scan-betterleaks.yml`.
- Updated `actions/checkout` from v6.0.2 to v6.0.3 in `ci-scan-betterleaks.yml`.

---

## 0.1.0 - 2026-02-21

### Overview

Initial public foundation release of the **validate-environment** GitHub Action.

This release establishes a structured validation framework for CI environments.
It includes runner verification, application validation, and GitHub token permission checks.
It introduces a comprehensive ShellSpec-based testing architecture.
It also establishes standardized repository governance.

v0.1.0 provides a stable baseline for reusable CI platform actions across the ecosystem.

---

### Added

#### Environment Validation

- Runner OS validation
- Application existence and version validation
- GitHub token permission validation
  - Supports explicit permission checks
  - Adds flexible `any` permission type

#### Testing & CI

- ShellSpec-based test framework
- Comprehensive unit tests for runner and validation architecture
- CI scanning workflow (`scan-all`)
- CI linting configuration

#### Developer Tooling

- Commit message generator script and agent
- Development setup scripts
- Test runner scripts
- Lefthook integration

#### Repository Governance

- LICENSE, README, SECURITY policy
- AI collaboration guidelines (`CLAUDE.md`)
- Documentation lint configuration
- Commit and secret validation rules
- Renovate configuration
- git-cliff changelog configuration

### Improved

- Simplified validation scripts for clarity and maintainability
- Reduced global variables in runner validation
- Unified validation output format
- Improved OS detection logic
- Increased test coverage across validation modules

### Notes

This version focuses on architectural stability and reproducibility.
Future releases will expand reusable workflows and additional CI platform utilities.
