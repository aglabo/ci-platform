#!/usr/bin/env bash
# src: .github/actions/ca-setup-repo/scripts/__tests__/unit/checkout-info-fail.unit.spec.sh
# @(#) : static checks for ca-setup-repo/action.yml (continue-on-error of checkout-info)
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash
# shellcheck disable=SC1107

# Test suite for action.yml
# Module: composite-action/setup-tool-repo (test_scope SR)
# Target: ca-setup-repo/action.yml, step continue-on-error (static checks)

# --- テスト対象 ---
# The YAML is read as text, not executed: action.yml itself is not Included
_COE_YML="${SHELLSPEC_PROJECT_ROOT}/.github/actions/ca-setup-repo/action.yml"

# --- 内部ヘルパー ---
# 定数
# A continue-on-error value written as an expression with spaces; used by the verbatim-read edge case
# shellcheck disable=SC2016
_COE_VALUE_EXPR='${{ always() }}'

# 関数
Include "${SHELLSPEC_PROJECT_ROOT}/.github/actions/ca-setup-repo/scripts/__tests__/helpers/yaml-step.sh"

##
# Print the `continue-on-error:` value of the runs step whose `name:` equals
# the given step name (see ys_step_value).
# @arg $1 name — step name (e.g. checkout-info)
# @arg $2 yml — path of the YAML file (default: _COE_YML)
# @stdout the continue-on-error: value (blank when the step has none)
# @return 0 on success, 1 when the file does not exist or no step has that name
_coe_step_value() {
  ys_step_value continue-on-error "$1" "${2:-$_COE_YML}"
}

##
# Write a copy of the real action.yml with `continue-on-error: <value>` added
# to the named step (see ys_mutant_add_key).
# Requires: ys_mutant_setup was called.
# @arg $1 name — step name (e.g. checkout-info)
# @arg $2 value — continue-on-error: value, written verbatim
# @stdout the path of the mutated copy
# @return 0 on success, 1 when the copy cannot be written
_coe_mutant_add_coe() {
  ys_mutant_add_key continue-on-error "$1" "$2" "$_COE_YML"
}

# --- テスト本体 ---
##
# action.yml of the public composite action ca-setup-repo.
# Static checks that step checkout-info has no continue-on-error, so a
# non-zero exit of checkout-info.sh fails the action.
Describe 'T-SR-COESR: ca-setup-repo/action.yml step continue-on-error'
  ##
  # The real action.yml, read as text.
  Describe 'Given: ca-setup-repo/action.yml is read as static text'
    Describe 'When: the continue-on-error of step checkout-info is read'
      Describe 'Then: [T-01-01] - a failing checkout-info.sh fails the action'
        It '[Normal] T-SR-COESR-01: checkout-info は continue-on-error を持たず失敗が action の失敗になる'
          When call _coe_step_value checkout-info
          The status should be success
          The output should be blank
        End
      End
    End

    Describe 'When: the continue-on-error of a step that does not exist is read'
      Describe 'Then: [T-01-02] - a missing step is an error, not a blank continue-on-error'
        It '[Error] T-SR-COESR-03: 存在しない step 名では失敗し何も出力しない'
          When call _coe_step_value no-such-step
          The status should be failure
          The output should be blank
        End
      End
    End
  End

  ##
  # A temp copy of action.yml with a continue-on-error added to checkout-info;
  # the reader must see it, so a blank result on the real file is not vacuous.
  Describe 'Given: a temporary copy of action.yml with a continue-on-error added to checkout-info'
    BeforeEach 'ys_mutant_setup'
    AfterEach 'ys_mutant_teardown'

    Describe 'When: the continue-on-error of step checkout-info is read from the copy'
      Describe 'Then: [T-01-02] - a failure-masking setting on checkout-info is detected'
        It '[Error] T-SR-COESR-02: continue-on-error: true を足したコピーでは true が読める'
          _mut=$(_coe_mutant_add_coe checkout-info true)
          When call _coe_step_value checkout-info "$_mut"
          The status should be success
          The output should equal 'true'
        End
      End

      Describe 'Then: [T-01-03] - an expression value is read verbatim'
        # shellcheck disable=SC2016
        It '[Edge] T-SR-COESR-05: ${{ always() }} を足したコピーではその値がそのまま読める'
          _mut=$(_coe_mutant_add_coe checkout-info "$_COE_VALUE_EXPR")
          When call _coe_step_value checkout-info "$_mut"
          The status should be success
          The output should equal "\${{ always() }}"
        End
      End
    End

    Describe 'When: the continue-on-error of step checkout-info is read from the copy re-indented by two spaces'
      Describe 'Then: [T-01-03] - the step keys are found at any indentation'
        It '[Edge] T-SR-COESR-06: インデントを 2 段深くしたコピーでも continue-on-error: true が読める'
          _mut=$(_coe_mutant_add_coe checkout-info true)
          _mut=$(ys_mutant_reindent "$_mut")
          When call _coe_step_value checkout-info "$_mut"
          The status should be success
          The output should equal 'true'
        End
      End
    End
  End

  ##
  # A temp copy of action.yml with a continue-on-error added to the step just
  # before checkout-info; the reader must keep it to its own step.
  Describe 'Given: a temporary copy of action.yml with a continue-on-error added to checkout-repo'
    BeforeEach 'ys_mutant_setup'
    AfterEach 'ys_mutant_teardown'

    Describe 'When: the continue-on-error of step checkout-info is read from the copy'
      Describe 'Then: [T-01-03] - the continue-on-error of an adjacent step is not attributed to checkout-info'
        It '[Edge] T-SR-COESR-04: checkout-repo に足した continue-on-error は checkout-info の値として読まれない'
          _mut=$(_coe_mutant_add_coe checkout-repo true)
          When call _coe_step_value checkout-info "$_mut"
          The status should be success
          The output should be blank
        End
      End
    End
  End
End
