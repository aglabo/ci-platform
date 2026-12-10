#!/usr/bin/env bash
# src: .github/actions/ca-setup-repo/scripts/__tests__/unit/checkout-info-skip.unit.spec.sh
# @(#) : static checks for ca-setup-repo/action.yml (skip condition of checkout-info)
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash
# shellcheck disable=SC1107

# Test suite for action.yml
# Module: composite-action/setup-tool-repo (test_scope SR)
# Target: ca-setup-repo/action.yml, step skip conditions (static checks)

# --- テスト対象 ---
# The YAML is read as text, not executed: action.yml itself is not Included
_SKP_YML="${SHELLSPEC_PROJECT_ROOT}/.github/actions/ca-setup-repo/action.yml"

# --- 内部ヘルパー ---
# 定数
# The skip condition the steps use to run only on a fresh checkout; used by the mutant and control cases
_SKP_COND_NOT_SKIPPED="steps.check-existing-repo.outputs.skip != 'true'"
# A skip condition wrapped in an expression with quotes; used by the verbatim-read edge case
_SKP_COND_WRAPPED="\${{ steps.check-existing-repo.outputs.skip == 'false' }}"

# 関数
Include "${SHELLSPEC_PROJECT_ROOT}/.github/actions/ca-setup-repo/scripts/__tests__/helpers/yaml-step.sh"

##
# Print the `if:` value of the runs step whose `name:` equals the given step
# name (see ys_step_value).
# @arg $1 name — step name (e.g. checkout-info)
# @arg $2 yml — path of the YAML file (default: _SKP_YML)
# @stdout the if: value (blank when the step has no if:)
# @return 0 on success, 1 when the file does not exist or no step has that name
_skip_step_if() {
  ys_step_value if "$1" "${2:-$_SKP_YML}"
}

##
# Write a copy of the real action.yml with `if: <cond>` added to the named
# step (see ys_mutant_add_key).
# Requires: ys_mutant_setup was called.
# @arg $1 name — step name (e.g. checkout-info)
# @arg $2 cond — if: value, written verbatim
# @stdout the path of the mutated copy
# @return 0 on success, 1 when the copy cannot be written
_skp_mutant_add_if() {
  ys_mutant_add_key if "$1" "$2" "$_SKP_YML"
}

# --- テスト本体 ---
##
# action.yml of the public composite action ca-setup-repo.
# Static checks that step checkout-info has no skip condition, so it runs
# whether check-existing-repo reports skip 'true' or not and repo-name,
# dir-name and sha are always set.
Describe 'T-SR-SKPSR: ca-setup-repo/action.yml step skip conditions'
  ##
  # The real action.yml, read as text.
  Describe 'Given: ca-setup-repo/action.yml is read as static text'
    Describe 'When: the if: of step checkout-info is read'
      Describe 'Then: [T-01-01] - checkout-info has no skip condition'
        It '[Normal] T-SR-SKPSR-01: checkout-info は if: を持たず skip の値に関わらず実行される'
          When call _skip_step_if checkout-info
          The status should be success
          The output should be blank
        End
      End
    End

    Describe 'When: the if: of step validate-repo-structure is read'
      Describe 'Then: [T-01-03] - the reader sees the skip condition of a step without id:'
        It '[Edge] T-SR-SKPSR-04: id: を持たない validate-repo-structure の skip 条件が読める (対照)'
          When call _skip_step_if validate-repo-structure
          The output should equal "$_SKP_COND_NOT_SKIPPED"
        End
      End
    End

    Describe 'When: the if: of a step that does not exist is read'
      Describe 'Then: [T-01-02] - a missing step is an error, not a blank if:'
        It '[Error] T-SR-SKPSR-05: 存在しない step 名では失敗し何も出力しない'
          When call _skip_step_if no-such-step
          The status should be failure
          The output should be blank
        End
      End
    End
  End

  ##
  # A temp copy of action.yml with an if: added to checkout-info; the reader
  # must see it, so a blank result on the real file is not vacuous.
  Describe 'Given: a temporary copy of action.yml with an if: added to checkout-info'
    BeforeEach 'ys_mutant_setup'
    AfterEach 'ys_mutant_teardown'

    Describe 'When: the if: of step checkout-info is read from the copy'
      Describe 'Then: [T-01-02] - a skip condition added to checkout-info is detected'
        It "[Error] T-SR-SKPSR-02: skip != 'true' の if: を足したコピーではその条件が読める"
          _mut=$(_skp_mutant_add_if checkout-info "$_SKP_COND_NOT_SKIPPED")
          When call _skip_step_if checkout-info "$_mut"
          The output should equal "$_SKP_COND_NOT_SKIPPED"
        End
      End

      Describe 'Then: [T-01-03] - other forms of the skip condition are read verbatim'
        # shellcheck disable=SC2016
        It '[Edge] T-SR-SKPSR-03: ${{ }} で包んだ skip == false の if: を足したコピーではその条件がそのまま読める'
          _mut=$(_skp_mutant_add_if checkout-info "$_SKP_COND_WRAPPED")
          When call _skip_step_if checkout-info "$_mut"
          The output should equal "\${{ steps.check-existing-repo.outputs.skip == 'false' }}"
        End
      End
    End
  End
End
