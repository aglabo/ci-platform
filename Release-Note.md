---
title: "ci-platform Release Notes v0.9.3"
version: "0.9.3"
date: 2026-12-07
tags:
  - release
  - reusable-workflows
summary: >
  This release fixes ca-run-secretlint to use the latest pnpm when package.json is missing
---

## ci-platform v0.9.3 - 2026-12-07

`ca-run-secretlint` now uses the latest pnpm in repositories that have no `package.json`.

## Highlights

### Fixed pnpm version resolution in `ca-run-secretlint`

Fixed `setup-pnpm` failing in repositories without a `package.json`.
The pnpm version is resolved in the following order of priority.

| Priority | Condition                     | pnpm version used                          |
| -------- | ----------------------------- | ------------------------------------------ |
| 1        | `pnpm-version` input is set   | The specified version                      |
| 2        | `package.json` does not exist | `latest`                                   |
| 3        | Otherwise                     | Empty (follows the `packageManager` field) |

### Added tests

- Updated the `ca-run-secretlint` unit tests.
- Added tests for the input priority and the `hashFiles` detection.
- Added tests for the `latest` fallback and the empty default.
- Added the `test-run-secretlint` job to `_tests_ca_composite-actions.yml`.

### Documentation updates

- Added the following steps to the release procedure in the developer guide.
  - Create a `-pre` tag on the implementation commit.
  - Relock `actions.lock`.

## Migration Notes

- Update the reference tag to `v0.9.3`.
- In a repository without `package.json`, the latest pnpm is used when `pnpm-version` is not specified.
- To keep using a specific version, set `pnpm-version` to that version.
