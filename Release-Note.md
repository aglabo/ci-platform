---
title: "ci-platform Release Notes v0.11.0"
version: "0.11.0"
date: 2026-12-30
tags:
  - release
  - reusable-workflows
summary: >
  This release updates the default arbitre and secretlint versions, and fixes config checkout and version detection
---

## ci-platform v0.11.0 - 2026-12-30

This release updates the default tool versions for linting and secret scanning.
It also fixes how the composite actions check out configs and detect tool versions.

## Highlights

### Updated default tool versions

| Workflow or action     | Input                | Before   | After    |
| ---------------------- | -------------------- | -------- | -------- |
| `ru-qa-actionlint.yml` | `version`            | `3.1.0`  | `3.2.0`  |
| `ru-scan-secrets.yml`  | `secretlint-version` | `14.1.0` | `15.5.0` |
| `ca-run-secretlint`    | `secretlint-version` | `14.1.0` | `15.5.0` |

### Safer config checkout

`ca-checkout-configs` now checks out a version as a tag, so a branch with the same name is not used.
When the tag cannot be checked out, the error shows the tag and the repository.
When no version is given for your own repository, its default branch is checked out.

### Fixed version detection

`ca-validate-environment` now reads the version of commands that print long `--version` output.
Specify only commands that print `--version` and exit.

### Recommended reference form

Reference ci-platform by a full version tag (`vX.Y.Z`).
ci-platform does not publish major tags such as `@v0`.

## Migration Notes

- Update the reference tag to `v0.11.0`.
- To keep the previous tool versions, set `version` or `secretlint-version` explicitly.
