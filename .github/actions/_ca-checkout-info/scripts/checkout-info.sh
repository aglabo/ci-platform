#!/usr/bin/env bash
# src: .github/actions/_ca-checkout-info/scripts/checkout-info.sh
# @(#) : resolve repo_name, dir_name and sha of a checkout and write them to GITHUB_OUTPUT
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash

set -euo pipefail

# Directory of this script, resolved to an absolute path (see resolve-sha.sh).
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=.github/actions/_ca-checkout-info/scripts/_libs/checkout-info.lib.sh
# shellcheck disable=SC1091
. "${SCRIPT_DIR}/_libs/checkout-info.lib.sh"

##
# @description Entry point of the _ca-checkout-info composite action. The only
#              place that reads the environment; unset variables are treated as
#              empty. Calls, in this fixed order and stopping at the first
#              failure: resolve_repo_name -> resolve_first_dir ->
#              resolve_head_sha -> emit_outputs. Error lines on stderr come from
#              the library; main prints nothing itself.
# @env INPUT_REPO — repository name in owner/repo form
# @env INPUT_PATH — checkout path (e.g. "./security-configs")
# @env GITHUB_OUTPUT — step output file (repo_name / dir_name / sha)
# @stderr one ::error:: line on error
# @return 0 on success, 1 when any stage fails
main() {
  local _repo _dir _sha
  _repo=$(resolve_repo_name "${INPUT_REPO:-}") || return 1
  _dir=$(resolve_first_dir "${INPUT_PATH:-}") || return 1
  _sha=$(resolve_head_sha "${INPUT_PATH:-}") || return 1
  emit_outputs "${GITHUB_OUTPUT:-}" "$_repo" "$_dir" "$_sha" || return 1
}

# Run main only when executed, not when sourced (see resolve-sha.sh).
if ! (return 0 2> /dev/null); then
  main "$@"
  exit $?
fi
