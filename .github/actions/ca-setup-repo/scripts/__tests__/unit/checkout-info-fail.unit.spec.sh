#!/usr/bin/env bash
# src: .github/actions/ca-setup-repo/scripts/__tests__/unit/checkout-info-fail.unit.spec.sh
# @(#) : static checks for ca-setup-repo/action.yml (continue-on-error of checkout-info)
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash

# Test suite for action.yml
# Module: composite-action/setup-tool-repo (test_scope SR)
# Target: ca-setup-repo/action.yml, step continue-on-error (static checks)

# --- テスト対象 ---
# The YAML is read, not executed: no Include
_COE_YML="${SHELLSPEC_PROJECT_ROOT}/.github/actions/ca-setup-repo/action.yml"

# --- 内部ヘルパー ---
# 定数
# A continue-on-error value written as an expression with spaces; used by the verbatim-read edge case
# shellcheck disable=SC2016
_COE_VALUE_EXPR='${{ always() }}'

# 関数
##
# Print the `continue-on-error:` value of the step of the runs section whose
# `name:` equals the given step name, kept verbatim with trailing spaces
# removed. The indentation of the step items is taken from the first `- ` item
# of the runs section, so any consistent indentation works. Only the step's own
# keys (on the `- ` line, or at the item indentation + 2) count.
# @arg $1 name — step name (e.g. checkout-info)
# @arg $2 yml — path of the YAML file (default: _COE_YML)
# @stdout the continue-on-error: value (blank when the step has none)
# @return 0 on success, 1 when the file does not exist or no step has that name
_coe_step_value() {
  local _yml="${2:-$_COE_YML}"
  [ -f "$_yml" ] || return 1
  gawk -v want="$1" '
    # End the current step: print its value when it is the wanted one
    function flush() {
      if (name == want) { found = 1; if (val != "") print val }
      name = val = ""
    }
    /^[^ #]/ { flush(); in_runs = /^runs:/; col = -1; next }
    # m[1] indent, m[2] "- " of a step item, m[3] key, m[4] value
    !in_runs || !match($0, /^( *)(- +)?([[:alnum:]_-]+):[ ]*(.*[^ ])?/, m) { next }
    { c = length(m[1] m[2]) }
    m[2] != "" && (col < 0 || c == col) { flush(); col = c }
    c != col { next }
    m[3] == "name" { name = gensub(/["\047]/, "", "g", m[4]) }
    m[3] == "continue-on-error" { val = m[4] }
    END { flush(); exit !found }
  ' "$_yml"
}

# 変異テスト用 (test support)
_COE_MUT_DIR=''

##
# Create a temp dir for mutated copies of action.yml.
# @return 0 on success, 1 when the dir cannot be created
_coe_mutant_setup() {
  _COE_MUT_DIR=$(mktemp -d) || return 1
}

##
# Remove the temp dir of mutated copies.
# @return 0 on success
_coe_mutant_teardown() {
  [ -n "$_COE_MUT_DIR" ] && rm -rf "$_COE_MUT_DIR"
  _COE_MUT_DIR=''
}

##
# Write a copy of the real action.yml into the temp dir with the line
# `continue-on-error: <value>` inserted right after `- name: <name>`, at the
# step's key indentation, so the step is found by name, as _coe_step_value
# finds it. The real file is never changed.
# Requires: _coe_mutant_setup was called.
# @arg $1 name — step name (e.g. checkout-info)
# @arg $2 value — continue-on-error: value, written verbatim
# @stdout the path of the mutated copy
# @return 0 on success, 1 when the copy cannot be written
_coe_mutant_add_coe() {
  _COE_VALUE="$2" gawk -v name="$1" '
    1
    match($0, /^( *)- +name: *(.*[^ ])/, m) && m[2] == name {
      print m[1] "  continue-on-error: " ENVIRON["_COE_VALUE"]
    }
  ' "$_COE_YML" > "${_COE_MUT_DIR}/mutant.yml" || return 1
  echo "${_COE_MUT_DIR}/mutant.yml"
}

##
# Write a copy of the given file into the temp dir with every line of the
# runs section indented by two more spaces (steps: at 4, step items at 6,
# step keys at 8). The YAML structure does not change.
# Requires: _coe_mutant_setup was called.
# @arg $1 src — path of the file to re-indent
# @stdout the path of the re-indented copy
# @return 0 on success, 1 when the copy cannot be written
_coe_mutant_reindent() {
  gawk '
    /^[^ #]/ { in_runs = /^runs:/ }
    in_runs && /^ / { $0 = "  " $0 }
    1
  ' "$1" > "${_COE_MUT_DIR}/reindented.yml" || return 1
  echo "${_COE_MUT_DIR}/reindented.yml"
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
    BeforeEach '_coe_mutant_setup'
    AfterEach '_coe_mutant_teardown'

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
          _mut=$(_coe_mutant_reindent "$_mut")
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
    BeforeEach '_coe_mutant_setup'
    AfterEach '_coe_mutant_teardown'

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
