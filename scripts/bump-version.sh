#!/usr/bin/env bash
# src: ./scripts/bump-version.sh
# @(#) : Unify the ci-platform version across package.json and action/workflow headers
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT
#
# Usage:
#   bash scripts/bump-version.sh [--dry-run] <new-version>
#   bash scripts/bump-version.sh 0.7.0
#   bash scripts/bump-version.sh --dry-run 0.7.0
#
# Updates:
#   - package.json                                   ("version")
#   - .github/actions/*/action.yml                   (header comment "# @version : X.Y.Z")
#   - .github/workflows/ru-*.yml                     (header comment "# @version : X.Y.Z")
#
# Not updated:
#   - "uses:" version refs (they must point to an existing tag)

set -euo pipefail

# shellcheck source=scripts/libs/args.lib.sh disable=SC1091
. "$(dirname "${BASH_SOURCE[0]}")/libs/args.lib.sh"

PROJECT_ROOT="$(git rev-parse --show-toplevel 2> /dev/null || { cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd; })"

# ── helpers ──────────────────────────────────────────────────────────────────

_usage() {
  cat >&2 << EOF
Usage: bash scripts/bump-version.sh [--dry-run] <new-version>
  <new-version>  X.Y.Z, without "v" (e.g. 0.7.0)
  --dry-run      Show what would change without modifying files
EOF
}

# Parse options and arguments into OPTIONS (DRY_RUN, VERSION, SHOW_HELP).
# VERSION is not required when help is requested.
_parse_options() {
  args_init
  args_flag DRY_RUN --dry-run
  args_positional VERSION

  if ! parse_args "$@"; then
    printf 'Error: %s\n' "$ARGS_ERROR" >&2
    _usage
    return 1
  fi
  [[ ${OPTIONS[SHOW_HELP]} == true ]] && return 0

  if [[ -z ${OPTIONS[VERSION]} ]]; then
    _usage
    return 1
  fi
  if [[ ! ${OPTIONS[VERSION]} =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
    printf 'Error: "%s" is not a valid version (expected X.Y.Z, no "v" prefix)\n' "${OPTIONS[VERSION]}" >&2
    return 1
  fi
}

# Edit one file with sed, showing the changed lines; write it back unless --dry-run.
# _apply <file> <sed-args...>
_apply() {
  local file="$1"
  shift
  sed -E "$@" "$file" > "$_TMP_FILE"

  if cmp -s "$file" "$_TMP_FILE"; then
    printf '  \033[33m–\033[0m %s\n' "$file"
    return 0
  fi
  printf '  \033[32m✓\033[0m %s\n' "$file"
  { diff "$file" "$_TMP_FILE" || true; } | sed -n 's/^[<>]/      &/p'
  [[ ${OPTIONS[DRY_RUN]} == true ]] || cat "$_TMP_FILE" > "$file"
}

# ── main ─────────────────────────────────────────────────────────────────────

main() {
  _parse_options "$@" || return 1
  if [[ ${OPTIONS[SHOW_HELP]} == true ]]; then
    _usage
    return 0
  fi

  local version="${OPTIONS[VERSION]}" mode="" f
  [[ ${OPTIONS[DRY_RUN]} == true ]] && mode=" (dry-run)"

  cd "$PROJECT_ROOT" || return 1
  _TMP_FILE="$(mktemp)"
  trap 'rm -f "$_TMP_FILE"' EXIT

  printf '\nBumping version to \033[1m%s\033[0m%s\n' "$version" "$mode"

  printf '\n[package.json]\n'
  if [[ -f package.json ]]; then
    # only the first "version" (not dependency entries)
    _apply package.json "0,/\"version\": \"[^\"]*\"/s//\"version\": \"${version}\"/"
  fi

  printf '\n[header @version]\n'
  for f in .github/actions/*/action.yml .github/workflows/ru-*.yml; do
    [[ -f $f ]] || continue
    if ! grep -q '^# @(#)' "$f"; then
      printf '  \033[31m!\033[0m %s (no @(#) line)\n' "$f"
    elif grep -q '^# @version' "$f"; then
      _apply "$f" "s/^# @version.*/# @version : ${version}/"
    else
      _apply "$f" "/^# @\(#\)/a # @version : ${version}"
    fi
  done

  printf '\nDone.\n'
}

main "$@"
exit $?
