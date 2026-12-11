#!/usr/bin/env bash
# src: .github/actions/_ca-checkout-repos/scripts/__tests__/functional/validate-inputs.functional.spec.sh
# @(#) : functional tests for validate-inputs.sh
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash
# shellcheck disable=SC2034,SC2154

# Functional test suite for validate-inputs.sh
# Target: _ca-checkout-repos/scripts/validate-inputs.sh

# --- テスト基盤 ---
# (ShellSpec DSL: Describe / Context / It / When / The)

# --- テスト対象 ---
# Script under test; executed with bash (not Included) by _vif_run
_VIF_SCRIPT="${SHELLSPEC_PROJECT_ROOT}/.github/actions/_ca-checkout-repos/scripts/validate-inputs.sh"

# --- 内部ヘルパー ---

##
# Create a temporary workspace and export it as GITHUB_WORKSPACE.
# Sets: _VIF_WORKSPACE — the temporary workspace directory.
# Exports: GITHUB_WORKSPACE.
# @return 0 on success, 1 when mktemp fails
_vif_setup() {
  _VIF_WORKSPACE="$(mktemp -d)" || return 1
  export GITHUB_WORKSPACE="$_VIF_WORKSPACE"
}

##
# Remove the temporary workspace and unset the inputs a case exported.
_vif_cleanup() {
  if [[ -n ${_VIF_WORKSPACE:-} ]]; then
    rm -rf -- "$_VIF_WORKSPACE"
  fi
  unset _VIF_WORKSPACE GITHUB_WORKSPACE INPUT_REPO INPUT_VERSION INPUT_VERSION_REQUIRED INPUT_PATH
}

##
# Export valid INPUT_REPO / INPUT_VERSION and the given version-required and path.
# @arg $1 version_required — value for INPUT_VERSION_REQUIRED
# @arg $2 path — value for INPUT_PATH
# Exports: INPUT_REPO, INPUT_VERSION, INPUT_VERSION_REQUIRED, INPUT_PATH.
_vif_set_inputs() {
  export INPUT_REPO="aglabo/global-configs"
  export INPUT_VERSION="v0.0.1"
  export INPUT_VERSION_REQUIRED="$1"
  export INPUT_PATH="$2"
}

##
# Run validate-inputs.sh with bash.
# @stdout / @stderr the script's output
# @return the script's exit code
_vif_run() {
  bash "$_VIF_SCRIPT"
}

# --- テスト本体 ---

##
# validate-inputs.sh: entry point that validates the _ca-checkout-repos inputs.
# Assigned test IDs: T-CCR-VIF-01 .. T-CCR-VIF-19
Describe 'validate-inputs.sh'
  BeforeEach '_vif_setup'
  AfterEach '_vif_cleanup'

  Describe 'T-CCR-VIF: main'
    Context 'Given: valid repo, version, version-required and path inputs'
      Context 'When: the script is executed'
        Context 'Then: [T-01-01] passes all three checks with exit 0 and no output'
          It '[Normal] T-CCR-VIF-01: required モードの正しい入力は exit 0 で出力なし'
            _vif_set_inputs "true" "configs/security-configs"
            When call _vif_run
            The status should equal 0
            The stdout should equal ""
            The stderr should equal ""
          End

          It '[Normal] T-CCR-VIF-02: optional モードの正しい入力は exit 0 で出力なし'
            _vif_set_inputs "false" "configs/global-configs"
            When call _vif_run
            The status should equal 0
            The stdout should equal ""
            The stderr should equal ""
          End
        End
      End
    End

    Context 'Given: an invalid version-required input'
      Context 'When: the script is executed'
        Context 'Then: [T-01-02] exits 1 with only the version-required error'
          It '[Error] T-CCR-VIF-03: version-required "yes" は exit 1 で version-required エラー'
            _vif_set_inputs "yes" "configs/global-configs"
            When call _vif_run
            The status should equal 1
            The stdout should equal ""
            The stderr should equal "::error::version-required: must be \"true\" or \"false\" (got: 'yes')"
          End

          It '[Edge] T-CCR-VIF-04: version-required "TRUE" (大文字) は exit 1 で version-required エラー'
            _vif_set_inputs "TRUE" "configs/global-configs"
            When call _vif_run
            The status should equal 1
            The stdout should equal ""
            The stderr should equal "::error::version-required: must be \"true\" or \"false\" (got: 'TRUE')"
          End

          It '[Edge] T-CCR-VIF-05: version-required 未設定は空値として exit 1 で version-required エラー'
            _vif_set_inputs "" "configs/global-configs"
            unset INPUT_VERSION_REQUIRED
            When call _vif_run
            The status should equal 1
            The stdout should equal ""
            The stderr should equal "::error::version-required: must be \"true\" or \"false\" (got: '')"
          End
        End
      End
    End

    Context 'Given: an invalid or empty repo input'
      Context 'When: the script is executed'
        Context 'Then: [T-01-03] exits 1 with only the repo error'
          It '[Error] T-CCR-VIF-06: owner のない repo "global-configs" は exit 1 で repo エラー'
            _vif_set_inputs "true" "configs/global-configs"
            export INPUT_REPO="global-configs"
            When call _vif_run
            The status should equal 1
            The stdout should equal ""
            The stderr should equal "::error::repo: invalid value 'global-configs'. Expected: ^[a-zA-Z][a-zA-Z0-9-]{0,38}/[a-zA-Z0-9_.-]{1,100}\$"
          End

          It '[Edge] T-CCR-VIF-07: 空の repo "" は exit 1 で repo の空値エラー'
            _vif_set_inputs "true" "configs/global-configs"
            export INPUT_REPO=""
            When call _vif_run
            The status should equal 1
            The stdout should equal ""
            The stderr should equal "::error::repo: value must not be empty"
          End
        End
      End
    End

    Context 'Given: a malformed version input in required mode'
      Context 'When: the script is executed'
        Context 'Then: [T-01-04] exits 1 with only the version error'
          It '[Error] T-CCR-VIF-08: "v" のない version "0.0.1" は exit 1 で version エラー'
            _vif_set_inputs "true" "configs/global-configs"
            export INPUT_VERSION="0.0.1"
            When call _vif_run
            The status should equal 1
            The stdout should equal ""
            The stderr should equal "::error::version: invalid value '0.0.1'. Expected: ^v[0-9]+\.[0-9]+\.[0-9]+\$"
          End

          It '[Edge] T-CCR-VIF-09: 2 要素の version "v1.2" は exit 1 で version エラー'
            _vif_set_inputs "true" "configs/global-configs"
            export INPUT_VERSION="v1.2"
            When call _vif_run
            The status should equal 1
            The stdout should equal ""
            The stderr should equal "::error::version: invalid value 'v1.2'. Expected: ^v[0-9]+\.[0-9]+\.[0-9]+\$"
          End
        End
      End
    End

    Context 'Given: an absolute, traversing, or empty path input'
      Context 'When: the script is executed'
        Context 'Then: [T-01-05] exits 1 with only the path error'
          It '[Error] T-CCR-VIF-10: 絶対パス "/tmp/x" は exit 1 で path エラー'
            _vif_set_inputs "true" "/tmp/x"
            When call _vif_run
            The status should equal 1
            The stdout should equal ""
            The stderr should equal "::error::path: must be relative to the workspace (got: '/tmp/x')"
          End

          It '[Error] T-CCR-VIF-11: ".." を含む path "../outside" は exit 1 で path エラー'
            _vif_set_inputs "true" "../outside"
            When call _vif_run
            The status should equal 1
            The stdout should equal ""
            The stderr should equal "::error::path: must not contain '..' (got: '../outside')"
          End

          It '[Edge] T-CCR-VIF-12: 空の path "" は exit 1 で path の空値エラー'
            _vif_set_inputs "true" ""
            When call _vif_run
            The status should equal 1
            The stdout should equal ""
            The stderr should equal "::error::path: value must not be empty"
          End
        End
      End
    End

    Context 'Given: two invalid inputs at once'
      Context 'When: the script is executed'
        Context 'Then: [T-01-06] reports only the first failure in version-required -> repo -> version -> path order'
          It '[Edge] T-CCR-VIF-13: repo "bad" + version-required "yes" は version-required エラーのみ'
            _vif_set_inputs "yes" "configs/global-configs"
            export INPUT_REPO="bad"
            When call _vif_run
            The status should equal 1
            The stdout should equal ""
            The stderr should equal "::error::version-required: must be \"true\" or \"false\" (got: 'yes')"
          End

          It '[Edge] T-CCR-VIF-14: repo "bad" + version "0.0.1" は repo エラーのみ'
            _vif_set_inputs "true" "configs/global-configs"
            export INPUT_REPO="bad"
            export INPUT_VERSION="0.0.1"
            When call _vif_run
            The status should equal 1
            The stdout should equal ""
            The stderr should equal "::error::repo: invalid value 'bad'. Expected: ^[a-zA-Z][a-zA-Z0-9-]{0,38}/[a-zA-Z0-9_.-]{1,100}\$"
          End

          It '[Edge] T-CCR-VIF-15: version "0.0.1" + path "../x" は version エラーのみ'
            _vif_set_inputs "true" "../x"
            export INPUT_VERSION="0.0.1"
            When call _vif_run
            The status should equal 1
            The stdout should equal ""
            The stderr should equal "::error::version: invalid value '0.0.1'. Expected: ^v[0-9]+\.[0-9]+\.[0-9]+\$"
          End
        End
      End
    End

    Context 'Given: an empty or whitespace-only version input'
      Context 'When: the script is executed'
        Context 'Then: [T-01-01] accepts an empty version in optional mode with exit 0 and no output'
          It '[Normal] T-CCR-VIF-16: version "" + version-required "false" は exit 0 で出力なし'
            _vif_set_inputs "false" "configs/x"
            export INPUT_VERSION=""
            When call _vif_run
            The status should equal 0
            The stdout should equal ""
            The stderr should equal ""
          End
        End

        Context 'Then: [T-01-02] rejects an empty version in required mode with exit 1 and one error'
          It '[Error] T-CCR-VIF-17: version "" + version-required "true" は exit 1 で version の空値エラー'
            _vif_set_inputs "true" "configs/x"
            export INPUT_VERSION=""
            When call _vif_run
            The status should equal 1
            The stdout should equal ""
            The stderr should equal "::error::validate-config-inputs: version must not be empty"
          End
        End

        Context 'Then: [T-01-03] rejects a whitespace-only version in both modes with exit 1 and one error'
          It '[Edge] T-CCR-VIF-18: version "   " + version-required "true" は exit 1 で version の空値エラー'
            _vif_set_inputs "true" "configs/x"
            export INPUT_VERSION="   "
            When call _vif_run
            The status should equal 1
            The stdout should equal ""
            The stderr should equal "::error::validate-config-inputs: version must not be empty"
          End

          It '[Edge] T-CCR-VIF-19: version "   " + version-required "false" は exit 1 で version の形式エラー (optional は "" のみ許容)'
            _vif_set_inputs "false" "configs/x"
            export INPUT_VERSION="   "
            When call _vif_run
            The status should equal 1
            The stdout should equal ""
            The stderr should equal "::error::version: invalid value '   '. Expected: ^v[0-9]+\.[0-9]+\.[0-9]+\$"
          End
        End
      End
    End
  End
End
