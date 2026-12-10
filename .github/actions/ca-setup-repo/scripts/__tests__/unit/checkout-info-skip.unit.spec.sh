#!/usr/bin/env bash
# src: .github/actions/ca-setup-repo/scripts/__tests__/unit/checkout-info-skip.unit.spec.sh
# @(#) : static checks for ca-setup-repo/action.yml (skip condition of checkout-info)
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash

# Test suite for action.yml
# Module: composite-action/setup-tool-repo (test_scope SR)
# Target: ca-setup-repo/action.yml, step skip conditions (static checks)

# --- テスト対象 ---
# The YAML is read, not executed: no Include
_SKP_YML="${SHELLSPEC_PROJECT_ROOT}/.github/actions/ca-setup-repo/action.yml"

# --- 内部ヘルパー ---
# 定数
# The skip condition the steps use to run only on a fresh checkout; used by the mutant and control cases
_SKP_COND_NOT_SKIPPED="steps.check-existing-repo.outputs.skip != 'true'"
# A skip condition wrapped in an expression with quotes; used by the verbatim-read edge case
_SKP_COND_WRAPPED="\${{ steps.check-existing-repo.outputs.skip == 'false' }}"

# 関数
##
# Print the `if:` value of the step of the runs section whose `name:` equals
# the given step name, kept verbatim with trailing spaces removed. The
# indentation of the step items is taken from the first `- ` item of the runs
# section, so any consistent indentation works. Only the step's own keys count.
# @arg $1 name — step name (e.g. checkout-info)
# @arg $2 yml — path of the YAML file (default: _SKP_YML)
# @stdout the if: value (blank when the step has no if:)
# @return 0 on success, 1 when the file does not exist or no step has that name
_skip_step_if() {
  local _yml="${2:-$_SKP_YML}"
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
    m[3] == "if" { val = m[4] }
    END { flush(); exit !found }
  ' "$_yml"
}

# 変異テスト用 (test support)
_SKP_MUT_DIR=''

##
# Create a temp dir for mutated copies of action.yml.
# @return 0 on success, 1 when the dir cannot be created
_skp_mutant_setup() {
  _SKP_MUT_DIR=$(mktemp -d) || return 1
}

##
# Remove the temp dir of mutated copies.
# @return 0 on success
_skp_mutant_teardown() {
  [ -n "$_SKP_MUT_DIR" ] && rm -rf "$_SKP_MUT_DIR"
  _SKP_MUT_DIR=''
}

##
# Write a copy of the real action.yml into the temp dir with the line
# `if: <cond>` inserted right after `- name: <name>`, at the step's key
# indentation, so the step is found by name, as _skip_step_if finds it. The
# real file is never changed.
# Requires: _skp_mutant_setup was called.
# @arg $1 name — step name (e.g. checkout-info)
# @arg $2 cond — if: value, written verbatim
# @stdout the path of the mutated copy
# @return 0 on success, 1 when the copy cannot be written
_skp_mutant_add_if() {
  _SKP_COND="$2" gawk -v name="$1" '
    1
    match($0, /^( *)- +name: *(.*[^ ])/, m) && m[2] == name {
      print m[1] "  if: " ENVIRON["_SKP_COND"]
    }
  ' "$_SKP_YML" > "${_SKP_MUT_DIR}/mutant.yml" || return 1
  echo "${_SKP_MUT_DIR}/mutant.yml"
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
    BeforeEach '_skp_mutant_setup'
    AfterEach '_skp_mutant_teardown'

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
