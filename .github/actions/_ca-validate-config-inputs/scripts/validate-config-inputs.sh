#!/usr/bin/env bash
# src: .github/actions/_ca-validate-config-inputs/scripts/validate-config-inputs.sh
# @(#) : validate the repo and config version inputs of the global-configs actions
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT
# shellcheck shell=bash

set -euo pipefail

# Directory of this script, resolved to an absolute path. dirname (not
# ${BASH_SOURCE[0]%/*}) yields "." for a path without a slash, so running
# `bash validate-config-inputs.sh` from this directory still finds _libs.
# NOTE: the library reassigns the global SCRIPT_DIR when sourced; do not use
# SCRIPT_DIR after the source line below.
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=.github/actions/_ca-validate-config-inputs/scripts/_libs/validate-config-inputs.lib.sh
# shellcheck disable=SC1091
. "${SCRIPT_DIR}/_libs/validate-config-inputs.lib.sh"

##
# @description Entry point. First checks that exactly 3 arguments were given
#              (otherwise prints a usage error and validates nothing). Then
#              validates the config repository and the config version, in this
#              fixed order and stopping at the first failure:
#              validate_repo -> validate_config_version. Validation error lines
#              on stderr come from the libraries; main prints only the usage
#              error itself.
# @arg $1 repo    — config repository (owner/repo)
# @arg $2 version — config version (v<X>.<Y>.<Z>; "" allowed in optional mode)
# @arg $3 mode    — "required" or "optional"
# @stdout (none)
# @stderr one ::error:: line on failure (usage error or validation error)
# @return 0 on success, 1 on a wrong argument count or any validation failure
main() {
  if [[ $# -ne 3 ]]; then
    echo "::error::validate-config-inputs: usage: validate-config-inputs.sh <repo> <version> <required|optional>" >&2
    return 1
  fi

  validate_repo "${1:-}" repo || return 1
  validate_config_version "${2:-}" version "${3:-}" || return 1
}

# Run main only when executed, not when sourced. `return` succeeds only while
# a file is being sourced (or inside a function), so the subshell fails when
# the script is executed.
if ! (return 0 2> /dev/null); then
  main "$@"
  exit $?
fi
