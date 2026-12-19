#!/usr/bin/env bash
# src: runners/libs/utils.lib.sh
# @(#) : common utility library
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# Refuse to load before init-vars.lib.sh. Checked before the guard below, so that
# sourcing again after init-vars.lib.sh still loads this file
if [[ -z ${_AGLA_LIB_DIR:-} ]]; then
  echo "Error: utils.lib.sh: source init-vars.lib.sh first" >&2
  return 1
fi

# Guard against double sourcing
[[ -n ${_LIB_UTILS_LOADED:-} ]] && return 0
readonly _LIB_UTILS_LOADED=1

# normalize_path()
# shellcheck source=runners/libs/path.lib.sh disable=SC1091 # path.lib.sh is in the same directory as this file
. "${_AGLA_LIB_DIR}/path.lib.sh"

# Exit code for a config file that is not found (EX_CONFIG, the BSD configuration error code)
readonly EXIT_CONFIG_NOT_FOUND=78

#
# @description Print the first path that is an existing file. Each path is passed through
#              normalize_path(); a rejected path is skipped without a message.
#              The caller decides what to do when no file is found
# @arg $@ string Config file paths in lookup order; relative paths are relative to PROJECT_ROOT.
#                A path may start with ${NAME}, such as ${XDG_CONFIG_HOME} or ${HOME}
# @stdout Normalized path of the first existing file; an empty string when there is none
# @exitcode 0 File found
# @exitcode 78 (EXIT_CONFIG_NOT_FOUND) No file found
#
resolve_configs() {
  local __candidate __path

  for __candidate in "$@"; do
    __path="$(normalize_path "$__candidate" 2> /dev/null)" || continue
    if [[ -f $__path ]]; then
      echo "$__path"
      return 0
    fi
  done
  echo ''
  return "$EXIT_CONFIG_NOT_FOUND"
}
