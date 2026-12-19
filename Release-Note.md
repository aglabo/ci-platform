---
title: "ci-platform Release Notes v0.10.0"
version: "0.10.0"
date: 2026-12-19
tags:
  - release
  - reusable-workflows
summary: >
  This release migrates from jactionlint to arbitre, upgrades betterleaks to v2, and syncs the runner scripts
---

## ci-platform v0.10.0 - 2026-12-19

This release moves GitHub Actions linting to arbitre and secret scanning to betterleaks v2.
It also syncs the runner scripts from the template.

## Highlights

### Migration from jactionlint to arbitre

`ru-qa-actionlint.yml` now runs arbitre.
The config file is `arbitre.yaml`, and the report artifact is `arbitre-report`.

### Upgrade to betterleaks v2

`ru-scan-secrets.yml` now scans merge commits and redacts detected values.
Configs in v1 format fail to load.

### Updated default tool versions

| Workflow               | Input     | Before               | After             |
| ---------------------- | --------- | -------------------- | ----------------- |
| `ru-qa-actionlint.yml` | `version` | `2.7.1` (actionlint) | `3.1.0` (arbitre) |
| `ru-scan-secrets.yml`  | `version` | `1.10.1`             | `2.0.3`           |

### Updated runner scripts

- `run-actionlint.sh` runs arbitre.
- `run-betterleaks.sh` changes how it scans staged changes (`--staged`) and outgoing commits (`--outgoing`).
- `run-markdownlint.sh` and `run-textlint.sh` resolve target files with gitignore-aware listing.
- All lint and scan runners require a config file, and exit with 78 when none is found.
- Added a declarative argument parser and path validation to `runners/libs/`.

### Enabled betterleaks hooks

`lefthook.yml` runs betterleaks again in `pre-commit`, `pre-push`, and `prepare-commit-msg`.

## Migration Notes

- Update the reference tag to `v0.10.0`.
- If you pin the `version` input of these workflows, update it to an arbitre or betterleaks v2 version.
- Rename your `jactionlint.yaml` to `arbitre.yaml`, and check its contents against arbitre.
- If you set `config-repo` for `ru-scan-secrets`, check that repository.
  It needs a `v0.0.2` tag with a betterleaks v2 config.
