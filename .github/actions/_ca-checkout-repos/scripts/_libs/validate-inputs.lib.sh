#!/usr/bin/env bash
# src: .github/actions/_ca-checkout-repos/scripts/_libs/validate-inputs.lib.sh
# @(#) : input validation for the _ca-checkout-repos internal action
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash
# shellcheck disable=SC1107

[ -n "${CHECKOUT_REPOS_VALIDATE_INPUTS_LIB_LOADED:-}" ] && return 0
CHECKOUT_REPOS_VALIDATE_INPUTS_LIB_LOADED=1

# Directory of the shared libraries (.github/actions/_libs)
_CCR_COMMON_LIB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)/_libs"
# shellcheck source=.github/actions/_libs/error.lib.sh
# shellcheck disable=SC1091
. "${_CCR_COMMON_LIB_DIR}/error.lib.sh" || return 1
# shellcheck source=.github/actions/_libs/path.lib.sh
# shellcheck disable=SC1091
. "${_CCR_COMMON_LIB_DIR}/path.lib.sh" || return 1

##
# @description Resolve the version-required input to a validate-config-inputs mode word.
#              Only exact lowercase "true" / "false" are accepted: the match is
#              case-sensitive and the value is not trimmed.
# @arg $1 value — version-required input value ("true" or "false")
# @stdout "required" for "true", "optional" for "false"; nothing on rejection
# @stderr on rejection, one line:
#         ::error::version-required: must be "true" or "false" (got: '<value>')
# @return 0 on success, 1 for any other value (including "")
resolve_version_mode() {
  local _value="$1"

  case "$_value" in
    true) echo "required" ;;
    false) echo "optional" ;;
    *)
      gha_error "version-required" 'must be "true" or "false"' "$_value"
      return 1
      ;;
  esac
}

##
# @description Validate the path input: where the checkout goes, relative to
#              the workspace root. A value starting with "/" is rejected here,
#              even when it lies inside <root> (validate_path would accept it).
#              Other values are delegated to validate_path (target "path"),
#              discarding the absolute path it prints. The path is not
#              restricted to configs/.
# @arg $1 value — path input value, relative to <root>
# @arg $2 root  — workspace root (the entry script passes ${GITHUB_WORKSPACE})
# @stdout nothing
# @stderr on rejection, exactly one line: for an absolute value
#         ::error::path: must be relative to the workspace (got: '<value>')
#         otherwise the one ::error:: line from validate_path
# @return 0 when the path is accepted, 1 when it is rejected
validate_checkout_path() {
  local _value="$1"
  local _root="$2"

  case "$_value" in
    /*)
      gha_error "path" "must be relative to the workspace" "$_value"
      return 1
      ;;
  esac
  validate_path "path" "$_value" "$_root" > /dev/null
}
