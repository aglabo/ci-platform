#!/usr/bin/env bash
# src: .github/actions/_ca-validate-config-inputs/scripts/__tests__/functional/validate-config-inputs.functional.spec.sh
# @(#) : functional tests for validate-config-inputs.sh
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash
# shellcheck disable=SC2034,SC2154

# Functional test suite for validate-config-inputs.sh
# Target: _ca-validate-config-inputs/scripts/validate-config-inputs.sh

# --- テスト対象 ---
# Script under test; executed with bash (not Included)
_MAINF_SCRIPT="${SHELLSPEC_PROJECT_ROOT}/.github/actions/_ca-validate-config-inputs/scripts/validate-config-inputs.sh"

# --- 内部ヘルパー ---
# 定数

# Valid owner/repo used by every case
_MAINF_REPO="aglabo/global-configs"

# Valid full v<X>.<Y>.<Z> config version
_MAINF_VERSION="v0.0.1"

# Expected pattern printed in a repo error line (validation.lib.sh validate_repo)
_MAINF_REPO_PATTERN='^[a-zA-Z][a-zA-Z0-9-]{0,38}/[a-zA-Z0-9_.-]{1,100}$'

# Expected pattern printed in a version error line (validate_config_version)
_MAINF_VERSION_PATTERN='^v[0-9]+\.[0-9]+\.[0-9]+$'

# Prefix of every error line printed for the validate-config-inputs scope
_MAINF_ERROR_PREFIX="::error::validate-config-inputs:"

# 関数

##
# @description Run the script from a given current directory. Use with
#              `When run` so the cd stays inside the example's subshell.
# @arg $1 dir         — current directory to run from
# @arg $2 script_path — script path as passed to bash (relative to dir)
# @arg $@ args        — remaining script arguments
_mainf_run_from() {
  local _dir="$1" _script_path="$2"
  shift 2
  cd "$_dir" || return 1
  bash "$_script_path" "$@"
}

Describe 'T-VCI-MAINVCI: validate-config-inputs.sh'
  Describe 'Given: a valid repo and a valid vX.Y.Z version'
    Describe 'When: the script runs in required mode'
      Describe 'Then: [T-01-01] - validation passes silently'
        It '[Normal] T-VCI-MAINVCI-01: exits 0 with no output in required mode'
          When run bash "$_MAINF_SCRIPT" "$_MAINF_REPO" "$_MAINF_VERSION" required
          The status should be success
          The stdout should equal ""
          The stderr should equal ""
        End
      End
    End

    Describe 'When: the script runs in optional mode'
      Describe 'Then: [T-01-01] - validation passes silently'
        It '[Normal] T-VCI-MAINVCI-02: exits 0 with no output in optional mode'
          When run bash "$_MAINF_SCRIPT" "$_MAINF_REPO" "$_MAINF_VERSION" optional
          The status should be success
          The stdout should equal ""
          The stderr should equal ""
        End
      End
    End

    Describe 'When: the script runs with an invalid mode'
      Describe 'Then: [T-01-08] - one invalid-mode error line is reported'
        It '[Error] T-VCI-MAINVCI-17: rejects the case variant mode Required'
          When run bash "$_MAINF_SCRIPT" "$_MAINF_REPO" "$_MAINF_VERSION" Required
          The status should equal 1
          The stdout should equal ""
          The stderr should equal "${_MAINF_ERROR_PREFIX} invalid mode 'Required' for version (expected: required|optional)"
        End

        It '[Error] T-VCI-MAINVCI-18: rejects an empty mode passed as the third argument'
          When run bash "$_MAINF_SCRIPT" "$_MAINF_REPO" "$_MAINF_VERSION" ""
          The status should equal 1
          The stdout should equal ""
          The stderr should equal "${_MAINF_ERROR_PREFIX} invalid mode '' for version (expected: required|optional)"
        End
      End
    End

    Describe 'When: the script is invoked by an unusual path or from another directory in required mode'
      Describe 'Then: [T-01-11] - the libraries are found and validation passes silently'
        It '[Edge] T-VCI-MAINVCI-21: finds its libraries when called by a path containing ..'
          When run _mainf_run_from "$SHELLSPEC_PROJECT_ROOT" \
            ".github/actions/_ca-resolve-sha/../_ca-validate-config-inputs/scripts/validate-config-inputs.sh" \
            "$_MAINF_REPO" "$_MAINF_VERSION" required
          The status should be success
          The stdout should equal ""
          The stderr should equal ""
        End

        It '[Edge] T-VCI-MAINVCI-22: finds its libraries when the current directory is not the repository root'
          When run _mainf_run_from "${SHELLSPEC_PROJECT_ROOT}/.github/actions" \
            "_ca-validate-config-inputs/scripts/validate-config-inputs.sh" \
            "$_MAINF_REPO" "$_MAINF_VERSION" required
          The status should be success
          The stdout should equal ""
          The stderr should equal ""
        End
      End
    End
  End

  Describe 'Given: a valid repo and an empty version'
    Describe 'When: the script runs in optional mode'
      Describe 'Then: [T-01-02] - the empty version is accepted silently'
        It '[Edge] T-VCI-MAINVCI-03: exits 0 with no output for an empty optional version'
          When run bash "$_MAINF_SCRIPT" "$_MAINF_REPO" "" optional
          The status should be success
          The stdout should equal ""
          The stderr should equal ""
        End
      End
    End

    Describe 'When: the script runs in required mode'
      Describe 'Then: [T-01-10] - one version empty error line is reported'
        It '[Error] T-VCI-MAINVCI-20: rejects an empty required version passed as a quoted argument'
          When run bash "$_MAINF_SCRIPT" "$_MAINF_REPO" "" required
          The status should equal 1
          The stdout should equal ""
          The stderr should equal "${_MAINF_ERROR_PREFIX} version must not be empty"
        End
      End
    End
  End

  Describe 'Given: an invalid repo and a valid vX.Y.Z version'
    Describe 'When: the script runs in required mode'
      Describe 'Then: [T-01-03] - one repo error line is reported'
        It '[Error] T-VCI-MAINVCI-04: rejects a repo without an owner'
          When run bash "$_MAINF_SCRIPT" "global-configs" "$_MAINF_VERSION" required
          The status should equal 1
          The stdout should equal ""
          The stderr should equal "::error::repo: invalid value 'global-configs'. Expected: ${_MAINF_REPO_PATTERN}"
        End

        It '[Error] T-VCI-MAINVCI-05: rejects a repo with an extra path segment'
          When run bash "$_MAINF_SCRIPT" "aglabo/global-configs/extra" "$_MAINF_VERSION" required
          The status should equal 1
          The stdout should equal ""
          The stderr should equal "::error::repo: invalid value 'aglabo/global-configs/extra'. Expected: ${_MAINF_REPO_PATTERN}"
        End
      End
    End
  End

  Describe 'Given: an empty repo passed as a quoted argument and a valid vX.Y.Z version'
    Describe 'When: the script runs in required mode'
      Describe 'Then: [T-01-09] - the argument count is accepted and one repo empty error line is reported'
        It '[Error] T-VCI-MAINVCI-19: rejects an empty repo passed as a quoted argument'
          When run bash "$_MAINF_SCRIPT" "" "$_MAINF_VERSION" required
          The status should equal 1
          The stdout should equal ""
          The stderr should equal "::error::repo: value must not be empty"
        End
      End
    End
  End

  Describe 'Given: an invalid repo and an invalid version'
    Describe 'When: the script runs in required mode'
      Describe 'Then: [T-01-04] - only the repo error line is reported'
        It '[Error] T-VCI-MAINVCI-06: stops at the repo check without checking the version'
          When run bash "$_MAINF_SCRIPT" "global-configs" "main" required
          The status should equal 1
          The stdout should equal ""
          The stderr should equal "::error::repo: invalid value 'global-configs'. Expected: ${_MAINF_REPO_PATTERN}"
        End
      End
    End
  End

  Describe 'Given: a valid repo and a whitespace-only version'
    Describe 'When: the script runs in required mode'
      Describe 'Then: [T-01-05] - the version is reported as empty'
        It '[Edge] T-VCI-MAINVCI-07: rejects a whitespace-only required version as empty'
          When run bash "$_MAINF_SCRIPT" "$_MAINF_REPO" "   " required
          The status should equal 1
          The stdout should equal ""
          The stderr should equal "::error::validate-config-inputs: version must not be empty"
        End
      End
    End

    Describe 'When: the script runs in optional mode'
      Describe 'Then: [T-01-05] - the version is reported as an invalid value'
        It '[Edge] T-VCI-MAINVCI-08: rejects a whitespace-only optional version as an invalid value'
          When run bash "$_MAINF_SCRIPT" "$_MAINF_REPO" "   " optional
          The status should equal 1
          The stdout should equal ""
          The stderr should equal "::error::version: invalid value '   '. Expected: ${_MAINF_VERSION_PATTERN}"
        End
      End
    End
  End

  Describe 'Given: a valid repo and a version not in vX.Y.Z form'
    Describe 'When: the script runs in required mode'
      Describe 'Then: [T-01-06] - one version error line is reported'
        It '[Error] T-VCI-MAINVCI-09: rejects a required version without the v prefix'
          When run bash "$_MAINF_SCRIPT" "$_MAINF_REPO" "0.0.1" required
          The status should equal 1
          The stdout should equal ""
          The stderr should equal "::error::version: invalid value '0.0.1'. Expected: ${_MAINF_VERSION_PATTERN}"
        End

        It '[Error] T-VCI-MAINVCI-11: rejects a branch name as a required version'
          When run bash "$_MAINF_SCRIPT" "$_MAINF_REPO" "main" required
          The status should equal 1
          The stdout should equal ""
          The stderr should equal "::error::version: invalid value 'main'. Expected: ${_MAINF_VERSION_PATTERN}"
        End
      End
    End

    Describe 'When: the script runs in optional mode'
      Describe 'Then: [T-01-06] - one version error line is reported'
        It '[Error] T-VCI-MAINVCI-10: rejects an optional version without the v prefix'
          When run bash "$_MAINF_SCRIPT" "$_MAINF_REPO" "0.0.1" optional
          The status should equal 1
          The stdout should equal ""
          The stderr should equal "::error::version: invalid value '0.0.1'. Expected: ${_MAINF_VERSION_PATTERN}"
        End

        It '[Error] T-VCI-MAINVCI-12: rejects a branch name as an optional version'
          When run bash "$_MAINF_SCRIPT" "$_MAINF_REPO" "main" optional
          The status should equal 1
          The stdout should equal ""
          The stderr should equal "::error::version: invalid value 'main'. Expected: ${_MAINF_VERSION_PATTERN}"
        End
      End
    End
  End

  Describe 'Given: a wrong number of arguments'
    Describe 'When: the script runs'
      Describe 'Then: [T-01-07] - one usage error line is reported and nothing is validated'
        It '[Error] T-VCI-MAINVCI-13: rejects 0 arguments'
          When run bash "$_MAINF_SCRIPT"
          The status should equal 1
          The stdout should equal ""
          The lines of stderr should equal 1
          The stderr should start with "$_MAINF_ERROR_PREFIX"
          The stderr should not include "invalid"
        End

        It '[Error] T-VCI-MAINVCI-14: rejects 1 argument (repo only)'
          When run bash "$_MAINF_SCRIPT" "$_MAINF_REPO"
          The status should equal 1
          The stdout should equal ""
          The lines of stderr should equal 1
          The stderr should start with "$_MAINF_ERROR_PREFIX"
          The stderr should not include "invalid"
        End

        It '[Error] T-VCI-MAINVCI-15: rejects 2 arguments (no mode)'
          When run bash "$_MAINF_SCRIPT" "$_MAINF_REPO" "$_MAINF_VERSION"
          The status should equal 1
          The stdout should equal ""
          The lines of stderr should equal 1
          The stderr should start with "$_MAINF_ERROR_PREFIX"
          The stderr should not include "invalid"
        End

        It '[Error] T-VCI-MAINVCI-16: rejects 4 arguments (valid triple plus an extra)'
          When run bash "$_MAINF_SCRIPT" "$_MAINF_REPO" "$_MAINF_VERSION" required extra
          The status should equal 1
          The stdout should equal ""
          The lines of stderr should equal 1
          The stderr should start with "$_MAINF_ERROR_PREFIX"
          The stderr should not include "invalid"
        End
      End
    End
  End
End
