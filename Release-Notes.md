---
title: "ci-platform Release Notes v0.9.4"
version: "0.9.4"
date: 2026-12-12
tags:
  - release
  - reusable-workflows
summary: >
  This release unifies the tool config checkout of the reusable workflows with ca-checkout-configs
---

## ci-platform v0.9.4 - 2026-12-12

The reusable workflows now check out their tool configurations in a unified way.
They use `ca-checkout-configs`.

## Highlights

### Unified config checkout in the reusable workflows

The reusable workflows now use `ca-checkout-configs` to check out the config repository.

| Workflow                | Tool                           | Shared config used        |
| ----------------------- | ------------------------------ | ------------------------- |
| `ru-qa-actionlint.yml`  | jactionlint                    | Pinned `security-configs` |
| `ru-qa-ghalint.yml`     | ghalint                        | Pinned `security-configs` |
| `ru-scan-secrets.yml`   | betterleaks                    | Pinned `security-configs` |
| `ru-lint-documents.yml` | textlint, markdownlint, cspell | `configs/global-configs/` |

### Updated default tool versions

| Workflow                | Input               | Before   | After    |
| ----------------------- | ------------------- | -------- | -------- |
| `ru-qa-actionlint.yml`  | `version`           | `2.7.0`  | `2.7.1`  |
| `ru-lint-documents.yml` | `doc-tools-version` | `v0.3.0` | `v0.3.1` |

### Added a version bump script

- Added `scripts/bump-version.sh`, a version bump script.
  - It sets the version in `package.json`.
  - It also updates the `# @version` headers of composite actions and reusable workflows.
  - It accepts an `X.Y.Z` version and supports `--dry-run`.
- Added `scripts/libs/args.lib.sh`, a declarative argument parser library.

### Documentation updates

- Updated the developer guide, references, and specifications for the unified config resolution.

## Migration Notes

- Update the reference tag to `v0.9.4`.
- If you set `config-repo` for `ru-scan-secrets`, that repository needs a `v0.0.1` tag.
  The betterleaks config is read from that tag.
