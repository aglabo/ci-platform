#!/usr/bin/env bash
# src: .github/actions/_ca-checkout-info/scripts/_libs/checkout-info.lib.sh
# @(#) : helper functions for the _ca-checkout-info composite action
#
# @version 0.9.3
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT
# shellcheck shell=bash
# shellcheck disable=SC1091

# Load guard: return early when this library has already been loaded. The
# guard is set first; a failed load of validation.lib.sh below returns 1,
# which makes the action fail, so the library is never sourced again
# afterwards.
# shellcheck disable=SC1107
[ -n "${CHECKOUT_INFO_LIB_LOADED:-}" ] && return 0
CHECKOUT_INFO_LIB_LOADED=1

# Directory of the shared libraries (.github/actions/_libs)
_CI_COMMON_LIB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)/_libs"

. "${_CI_COMMON_LIB_DIR}/validation.lib.sh" || return 1
. "${_CI_COMMON_LIB_DIR}/output.lib.sh" || return 1

##
# @description Confirm a repository name in owner/repo form with validate_repo
#              and print it unchanged.
# @arg $1 repo — repository name (e.g. "aglabo/ci-platform")
# @stdout the repository name as given, as one line; nothing on error
# @stderr one ::error::repo line from validate_repo on error
# @return 0 on success, non-zero when validate_repo rejects the value
resolve_repo_name() {
  local _repo="$1"
  validate_repo "$_repo" || return 1
  printf '%s\n' "$_repo"
}

##
# @description Print the first directory name of a checkout path, counted from
#              the checkout root. Contract: convert every backslash to "/",
#              remove a leading "./" (or ".\"), then print the part before the
#              first "/". A trailing slash does not change the result, and a
#              path without a leading "./" is used as it is. The name is the
#              actual directory, so a repository checked out as ./security-configs
#              gives security-configs whatever its repository name, and
#              ./deps/alias-name gives deps.
# @arg $1 path — checkout path (e.g. "./security-configs")
#              An empty path, or a path with no directory name left after the
#              leading "./" is removed ("." and "./"), is an error.
# @stdout the first directory name, as one line; nothing on error
# @stderr one ::error::checkout path line from gha_error on error:
#         "value must not be empty" for an empty path, and
#         "has no directory name (got: '<path>')" otherwise
# @return 0 on success, 1 when the path is empty or has no directory name
resolve_first_dir() {
  local _path="$1"
  if [ -z "$_path" ]; then
    gha_error "checkout path"
    return 1
  fi
  _path="${_path//\\//}"
  _path="${_path#./}"
  local _dir="${_path%%/*}"
  if [ -z "$_dir" ] || [ "$_dir" = "." ]; then
    gha_error "checkout path" "has no directory name" "$1"
    return 1
  fi
  printf '%s\n' "$_dir"
}

##
# @description Print the HEAD commit SHA of a checkout path, after checking that
#              it is a 40-digit hex string (git rev-parse HEAD).
# @arg $1 path — checkout path (e.g. "./tools/ci-platform")
#              An empty path is an error: git -C "" would read the current
#              directory and report another repository's SHA.
# @stdout the 40-digit HEAD SHA, as one line; nothing on error
# @stderr one ::error::checkout path line from gha_error when the path is empty,
#         git fails (git's own fatal: text may also appear) or the result is not
#         a 40-digit hex SHA
# @return 0 on success, 1 when the path is empty, git fails, or the result is
#         not a 40-digit hex SHA
resolve_head_sha() {
  local _path="$1"
  local _sha
  if [ -z "$_path" ]; then
    gha_error "checkout path"
    return 1
  fi
  if ! _sha="$(git -C "$_path" rev-parse HEAD)"; then
    gha_error "checkout path" "not a git checkout" "$_path"
    return 1
  fi
  if ! [[ $_sha =~ ^[0-9a-f]{40}$ ]]; then
    gha_error "checkout path" "not a 40-digit hex SHA" "$_sha"
    return 1
  fi
  printf '%s\n' "$_sha"
}

##
# @description Check that an output value contains neither CR nor LF.
# @arg $1 key   — output key, used in the error message (e.g. "repo_name")
# @arg $2 value — output value to check
# @stdout (none)
# @stderr one ::error:: line from gha_error when the value contains CR or LF
# @return 0 when the value has no CR or LF, 1 otherwise
_ci_check_no_line_break() {
  if [[ $2 == *[$'\r\n']* ]]; then
    gha_error "$1" "must not contain CR or LF" "$2"
    return 1
  fi
}

##
# @description Append one "key=value" line to the step output file with
#              write_output. When the write fails, report the key with gha_error.
# @arg $1 file  — output file path (GITHUB_OUTPUT)
# @arg $2 key   — output key
# @arg $3 value — output value
# @stderr ::error::<key>: failed to write, when write_output fails
# @return 0 on success, 1 when the write fails
_ci_write_output() {
  write_output "$1" "$2" "$3" && return 0
  gha_error "$2" "$GHA_MSG_WRITE_FAILED" "$3"
  return 1
}

##
# @description Append the checkout information to the step output file
#              (GITHUB_OUTPUT) as "repo_name=<repo>", "dir_name=<dir>" and
#              "sha=<sha>", in this order, each written by write_output.
#              The output file (validate_output_file) and all three values
#              (no CR or LF) are checked before the first write, so a failed
#              check leaves the file unchanged. A write that fails after that
#              is reported by _ci_write_output with the failing key; the lines
#              already written stay in the file.
# @arg $1 file — output file path (GITHUB_OUTPUT)
# @arg $2 repo — repository name (e.g. "aglabo/ci-platform")
# @arg $3 dir  — first directory name of the checkout path
# @arg $4 sha  — 40-digit HEAD SHA
# @stdout (none)
# @stderr one ::error:: line from gha_error when the output file path is empty
#         or not usable, when a value contains CR or LF, or when a write fails
# @return 0 on success, 1 when the output file is unusable, a value contains
#         CR or LF, or a write fails
emit_outputs() {
  if ! validate_output_file "$1"; then
    gha_error "$GHA_TARGET_GITHUB_OUTPUT" "$GHA_MSG_NOT_WRITABLE" "$1"
    return 1
  fi
  _ci_check_no_line_break repo_name "$2" || return 1
  _ci_check_no_line_break dir_name "$3" || return 1
  _ci_check_no_line_break sha "$4" || return 1
  _ci_write_output "$1" repo_name "$2" || return 1
  _ci_write_output "$1" dir_name "$3" || return 1
  _ci_write_output "$1" sha "$4" || return 1
}
