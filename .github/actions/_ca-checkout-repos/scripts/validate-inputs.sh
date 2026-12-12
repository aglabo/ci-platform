#!/usr/bin/env bash
# src: .github/actions/_ca-checkout-repos/scripts/validate-inputs.sh
# @(#) : validate the inputs of the _ca-checkout-repos internal action
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash

set -euo pipefail

# Directory of this script, resolved to an absolute path (see checkout-info.sh).
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# validate-config-inputs.sh, resolved before sourcing the library: sourced
# libraries may reassign globals such as SCRIPT_DIR.
_CCR_VALIDATE_CONFIG_INPUTS="${SCRIPT_DIR}/../../_ca-validate-config-inputs/scripts/validate-config-inputs.sh"
# shellcheck source=.github/actions/_ca-checkout-repos/scripts/_libs/validate-inputs.lib.sh
# shellcheck disable=SC1091
. "${SCRIPT_DIR}/_libs/validate-inputs.lib.sh"

##
# @description Entry point of the _ca-checkout-repos composite action. The only
#              place that reads the environment; unset variables are treated as
#              empty. Validates, in this fixed order and stopping at the first
#              failure: resolve_version_mode -> validate-config-inputs.sh
#              (repo / version in the resolved mode) -> validate_checkout_path.
#              Error lines on stderr come from the libraries and
#              validate-config-inputs.sh; main prints nothing itself.
# @env INPUT_REPO — config repository (owner/repo)
# @env INPUT_VERSION — config version (v<X>.<Y>.<Z>)
# @env INPUT_VERSION_REQUIRED — "true" or "false"
# @env INPUT_PATH — checkout path, relative to GITHUB_WORKSPACE
# @env GITHUB_WORKSPACE — workspace root
# @stdout (none)
# @stderr one ::error:: line on failure
# @return 0 when every input is valid, 1 when any check fails
main() {
  local _mode
  _mode=$(resolve_version_mode "${INPUT_VERSION_REQUIRED:-}") || return 1
  bash "$_CCR_VALIDATE_CONFIG_INPUTS" "${INPUT_REPO:-}" "${INPUT_VERSION:-}" "$_mode" || return 1
  validate_checkout_path "${INPUT_PATH:-}" "${GITHUB_WORKSPACE:-}" || return 1
}

# Run main only when executed, not when sourced (see checkout-info.sh).
if ! (return 0 2> /dev/null); then
  main "$@"
  exit $?
fi
