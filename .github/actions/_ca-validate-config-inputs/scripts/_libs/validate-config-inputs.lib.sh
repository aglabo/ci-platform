#!/usr/bin/env bash
# src: .github/actions/_ca-validate-config-inputs/scripts/_libs/validate-config-inputs.lib.sh
# @(#) : config input validation (config version) shared by global-configs actions
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash
# shellcheck disable=SC1107

[ -n "${VALIDATE_CONFIG_INPUTS_LIB_LOADED:-}" ] && return 0
VALIDATE_CONFIG_INPUTS_LIB_LOADED=1

# Directory of the shared libraries (.github/actions/_libs)
_VCI_COMMON_LIB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)/_libs"
# shellcheck source=.github/actions/_libs/validation.lib.sh
# shellcheck disable=SC1091
. "${_VCI_COMMON_LIB_DIR}/validation.lib.sh" || return 1

##
# @description Validate a config version input (full v<X>.<Y>.<Z> form).
# @arg $1 value      — version string to validate (e.g. "v0.0.1")
# @arg $2 field_name — name for error messages (e.g. "security-version")
# @arg $3 mode       — "required" or "optional" ("optional" accepts exactly "" silently and sends
#                      whitespace-only values (including tabs) to the invalid-value check;
#                      "required" rejects empty or whitespace-only values (any whitespace, including tabs)
#                      as "must not be empty";
#                      any other mode, including "" or a case variant, is rejected with an ::error::)
# @stdout (none)
# @stderr ::error:: message on failure only
# @return 0 on success, 1 on failure
validate_config_version() {
  local _value="$1"
  local _field_name="$2"
  local _mode="$3"

  case "$_mode" in
    required | optional) ;;
    *)
      echo "::error::validate-config-inputs: invalid mode '${_mode}' for ${_field_name} (expected: required|optional)" >&2
      return 1
      ;;
  esac

  [[ $_mode == "optional" && -z $_value ]] && return 0

  if [[ $_mode == "required" && -z ${_value//[[:space:]]/} ]]; then
    echo "::error::validate-config-inputs: ${_field_name} must not be empty" >&2
    return 1
  fi

  validate_symbol "$_value" "$_field_name" '^v[0-9]+\.[0-9]+\.[0-9]+$' 0
}
