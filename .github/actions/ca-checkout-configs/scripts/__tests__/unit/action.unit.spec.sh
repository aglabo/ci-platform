#!/usr/bin/env bash
# src: .github/actions/ca-checkout-configs/scripts/__tests__/unit/action.unit.spec.sh
# @(#) : checks for ca-checkout-configs/action.yml (metadata, inputs, outputs, runs steps)
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash
# shellcheck disable=SC2016

# Test suite for action.yml
# Module: ca-checkout-configs (test_scope CGC)
# Target: ca-checkout-configs/action.yml (static checks)

# --- テスト対象 ---
# The YAML is read, not executed: no Include
_ACT_YML="${SHELLSPEC_PROJECT_ROOT}/.github/actions/ca-checkout-configs/action.yml"

# --- ヘルパー ---
Include "${SHELLSPEC_PROJECT_ROOT}/.github/actions/ca-setup-repo/scripts/__tests__/helpers/yaml-step.sh"

# --- 内部ヘルパー ---
# 定数
_ACT_STEP_NAMES='global-configs security-configs'
_ACT_REPOS_USES='$/.github/actions/_ca-checkout-repos'

# 関数
##
# Print the body of one top-level section of action.yml (the lines after
# `<key>:` up to, not including, the next top-level key).
# @arg $1 key — top-level key name (e.g. inputs, outputs, runs)
# @arg $2 yml — path of the YAML file (default: _ACT_YML)
# @stdout the section body lines
# @return 0 on success, 1 when the file does not exist
_act_section() {
  local _yml="${2:-$_ACT_YML}"
  [ -f "$_yml" ] || return 1
  awk -v key="$1" '
    /^[^ #]/ { in_section = ($0 ~ ("^" key ":")); next }
    in_section { print }
  ' "$_yml"
}

##
# Print the direct child key names (2-space indent) of one top-level section,
# sorted, one per line.
# @arg $1 key — top-level key name (e.g. inputs, outputs)
# @arg $2 yml — path of the YAML file (default: _ACT_YML)
# @stdout the sorted child key names
# @return 0 on success, 1 when the file does not exist
_act_child_names() {
  local _yml="${2:-$_ACT_YML}"
  [ -f "$_yml" ] || return 1
  _act_section "$1" "$_yml" | sed -n 's/^  \([^ #][^:]*\):.*$/\1/p' | LC_ALL=C sort
}

##
# Print the raw value (quotes kept) of one key (4-space indent) of a direct
# child of a top-level section.
# @arg $1 section — top-level key name (inputs, outputs)
# @arg $2 name — child key name
# @arg $3 key — key of the child block (default, required, value, description)
# @stdout the raw value (blank when the key is absent)
# @return 0 on success, 1 when the file does not exist
_act_child_raw_field() {
  [ -f "$_ACT_YML" ] || return 1
  _act_section "$1" | awk -v name="$2" -v key="$3" '
    /^  [^ #]/ { in_child = ($0 ~ ("^  " name ":")); next }
    in_child && $0 ~ ("^    " key ":") { v = $0; sub(/^    [^:]*:[ ]*/, "", v); sub(/[ ]+$/, "", v); print v }
  '
}

##
# Print one key of a child block with surrounding quotes removed.
# @arg $1 section, $2 name, $3 key — see _act_child_raw_field
_act_child_field() {
  _act_child_raw_field "$@" | sed -e "s/^[\"']//" -e "s/[\"']\$//"
  return "${PIPESTATUS[0]}"
}

##
# Print the raw default of security-configs-version in the given YAML file.
# @arg $1 yml — path of the YAML file
_act_default_of() {
  local _ACT_YML="$1"
  _act_child_raw_field inputs security-configs-version default
}

##
# Print the with.token of both steps (blank when neither has one).
_act_tokens() {
  _act_step_with token global-configs
  _act_step_with token security-configs
}

##
# Print the top-level scalar value of one key, quotes removed.
# @arg $1 key — top-level key (name)
_act_top_value() {
  [ -f "$_ACT_YML" ] || return 1
  sed -n "s/^$1:[ ]*//p" "$_ACT_YML" | sed -e "s/^[\"']//" -e "s/[\"']\$//"
}

##
# Print the value of `runs.using`.
_act_runs_using() {
  [ -f "$_ACT_YML" ] || return 1
  _act_section runs | sed -n 's/^  using:[ ]*\(.*[^ ]\)[ ]*$/\1/p'
}

##
# Print the `name:` values of the runs steps in file order, space-joined.
# @arg $1 yml — path of the YAML file (default: _ACT_YML)
_act_step_names() {
  local _yml="${1:-$_ACT_YML}"
  [ -f "$_yml" ] || return 1
  gawk -e "$_YS_WALK_AWK" -e '
    END {
      for (s = 1; s <= steps; s++) out = out (s > 1 ? " " : "") name[s]
      if (out != "") print out
    }
  ' "$_yml"
}

##
# Print the `name:` values of the runs steps that have a `uses:` key.
# @arg $1 yml — path of the YAML file (default: _ACT_YML)
_act_uses_steps() {
  local _yml="${1:-$_ACT_YML}"
  [ -f "$_yml" ] || return 1
  gawk -e "$_YS_WALK_AWK" -e '
    END {
      for (s = 1; s <= steps; s++) if ((s, "uses") in val) out = out (out != "" ? " " : "") name[s]
      if (out != "") print out
    }
  ' "$_yml"
}

##
# Print the value of a `with:` child of a runs step, verbatim.
# @arg $1 key — key under with:, $2 name — step name, $3 yml (default: _ACT_YML)
_act_step_with() {
  _ys_lookup "$2" "${3:-$_ACT_YML}" "with.$1"
}

##
# Write a copy of the real action.yml, changed by a sed script, into the
# yaml-step temp dir (YS_MUT_DIR). Requires: ys_mutant_setup was called.
# @arg $1 script — sed script changing the copy
# @stdout the path of the mutated copy
_act_mutant_copy() {
  sed -e "$1" "$_ACT_YML" > "${YS_MUT_DIR}/mutant.yml" || return 1
  echo "${YS_MUT_DIR}/mutant.yml"
}

# Test workflow that runs the action for real (read as text, never executed)
_WF_YML="${SHELLSPEC_PROJECT_ROOT}/.github/workflows/_tests_ca_composite-actions.yml"
_WF_JOB='test-checkout-configs'

##
# Print the body of one job of the test workflow (the lines after
# `  <job>:` up to, not including, the next job key).
# @arg $1 job — job id
# @stdout the job body lines (blank when the job is absent)
# @return 0 on success, 1 when the workflow file does not exist
_wf_job() {
  [ -f "$_WF_YML" ] || return 1
  awk -v job="$1" '
    /^[^ #]/ { in_jobs = ($0 ~ /^jobs:/); next }
    in_jobs && /^  [^ #]/ { in_job = ($0 ~ ("^  " job ":")); next }
    in_job { print }
  ' "$_WF_YML"
}

##
# Print the lines of one step of a job (from `      - name: <step>` up to,
# not including, the next step).
# @arg $1 job — job id, $2 step — step name
# @stdout the step lines (blank when the step is absent)
_wf_step() {
  _wf_job "$1" | awk -v step="$2" '
    /^      - name:/ { in_step = ($0 == "      - name: " step); }
    in_step { print }
  '
}

# --- テスト本体 ---
##
# action.yml of the public composite action ca-checkout-configs.
# Static checks on the metadata, inputs, outputs and runs steps.
Describe 'T-CGC-ACT: ca-checkout-configs/action.yml'
  Describe 'Given: ca-checkout-configs/action.yml is read as static text'
    Describe 'When: the top-level metadata is inspected'
      It '[Normal] T-CGC-ACT-01: name は checkout-configs である'
        When call _act_top_value name
        The output should equal 'checkout-configs'
      End

      It '[Normal] T-CGC-ACT-02: runs.using は composite である'
        When call _act_runs_using
        The output should equal 'composite'
      End
    End

    Describe 'When: the inputs section is inspected'
      It '[Normal] T-CGC-ACT-03: inputs は repo と security-configs-version である'
        When call _act_child_names inputs
        The output should equal "$(printf 'repo\nsecurity-configs-version')"
      End

      It '[Normal] T-CGC-ACT-28: repo の default の生テキストは "aglabo/global-configs" である'
        When call _act_child_raw_field inputs repo default
        The output should equal '"aglabo/global-configs"'
      End

      It '[Normal] T-CGC-ACT-30: repo は required: false である'
        When call _act_child_field inputs repo required
        The output should equal 'false'
      End

      It '[Normal] T-CGC-ACT-29: repo は空でない description を持つ'
        When call _act_child_field inputs repo description
        The output should not be blank
      End

      It '[Normal] T-CGC-ACT-04: security-configs-version は required: false である'
        When call _act_child_field inputs security-configs-version required
        The output should equal 'false'
      End

      It '[Normal] T-CGC-ACT-05: security-configs-version の default の生テキストは "v0.0.1" である'
        When call _act_child_raw_field inputs security-configs-version default
        The output should equal '"v0.0.1"'
      End

      It '[Normal] T-CGC-ACT-06: security-configs-version は空でない description を持つ'
        When call _act_child_field inputs security-configs-version description
        The output should not be blank
      End
    End

    Describe 'When: the outputs section is inspected'
      It '[Normal] T-CGC-ACT-07: outputs は global-configs と security-configs である'
        When call _act_child_names outputs
        The output should equal "$(printf 'global-configs\nsecurity-configs')"
      End

      It '[Normal] T-CGC-ACT-08: global-configs の value は steps.global-configs の checked-out である'
        When call _act_child_field outputs global-configs value
        The output should equal '${{ steps.global-configs.outputs.checked-out }}'
      End

      It '[Normal] T-CGC-ACT-09: security-configs の value は steps.security-configs の checked-out である'
        When call _act_child_field outputs security-configs value
        The output should equal '${{ steps.security-configs.outputs.checked-out }}'
      End
    End

    Describe 'When: the runs steps are inspected'
      It '[Normal] T-CGC-ACT-10: runs.steps の name はファイル順に global-configs, security-configs である'
        When call _act_step_names
        The output should equal "$_ACT_STEP_NAMES"
      End

      It '[Normal] T-CGC-ACT-11: uses: を持つ step は 2 つとも _ca-checkout-repos である'
        When call _act_uses_steps
        The output should equal "$_ACT_STEP_NAMES"
      End

      It '[Normal] T-CGC-ACT-12: global-configs の uses は $/ 形式の _ca-checkout-repos である'
        When call ys_step_value uses global-configs "$_ACT_YML"
        The output should equal "$_ACT_REPOS_USES"
      End

      It '[Normal] T-CGC-ACT-13: security-configs の uses は $/ 形式の _ca-checkout-repos である'
        When call ys_step_value uses security-configs "$_ACT_YML"
        The output should equal "$_ACT_REPOS_USES"
      End
    End

    Describe 'When: the global-configs (latest) step with: is inspected'
      It '[Normal] T-CGC-ACT-14: with.repo は ${{ inputs.repo }} である'
        When call _act_step_with repo global-configs
        The output should equal '${{ inputs.repo }}'
      End

      It '[Normal] T-CGC-ACT-15: with.version は空文字 "" である (デフォルトブランチ)'
        When call _act_step_with version global-configs
        The output should equal '""'
      End

      It '[Normal] T-CGC-ACT-16: with.path は configs/global-configs である'
        When call _act_step_with path global-configs
        The output should equal 'configs/global-configs'
      End

      It '[Error] T-CGC-ACT-17: with.version-required を持たない (version は任意)'
        When call _act_step_with version-required global-configs
        The status should be success
        The output should be blank
      End
    End

    Describe 'When: the security-configs (versioned) step with: is inspected'
      It '[Normal] T-CGC-ACT-18: with.repo は ${{ inputs.repo }} である'
        When call _act_step_with repo security-configs
        The output should equal '${{ inputs.repo }}'
      End

      It '[Normal] T-CGC-ACT-19: with.version は ${{ inputs.security-configs-version }} である'
        When call _act_step_with version security-configs
        The output should equal '${{ inputs.security-configs-version }}'
      End

      It '[Normal] T-CGC-ACT-20: with.version-required は "true" である'
        When call _act_step_with version-required security-configs
        The output should equal '"true"'
      End

      It '[Normal] T-CGC-ACT-21: with.path は configs/security-configs である'
        When call _act_step_with path security-configs
        The output should equal 'configs/security-configs'
      End
    End

    Describe 'When: the steps are checked for unsafe settings'
      It '[Error] T-CGC-ACT-22: global-configs に continue-on-error キーがない'
        When call ys_step_has_key continue-on-error global-configs "$_ACT_YML"
        The status should equal 1
      End

      It '[Error] T-CGC-ACT-23: security-configs に continue-on-error キーがない'
        When call ys_step_has_key continue-on-error security-configs "$_ACT_YML"
        The status should equal 1
      End

      It '[Error] T-CGC-ACT-24: どちらの step にも with.token がない'
        When call _act_tokens
        The status should be success
        The output should be blank
      End
    End
  End

  ##
  # A temp copy of action.yml with one thing broken; the static checks above
  # must turn RED on it. The source action.yml is never changed.
  Describe 'Given: a mutated temporary copy of action.yml'
    BeforeEach 'ys_mutant_setup'
    AfterEach 'ys_mutant_teardown'

    Describe 'When: a check runs against a broken copy'
      It '[Error] T-CGC-ACT-25: default を v0.0.2 に変えたコピーは default の検査と一致しない'
        _mut=$(_act_mutant_copy 's/default: "v0.0.1"/default: "v0.0.2"/')
        When call _act_default_of "$_mut"
        The output should not equal '"v0.0.1"'
        The output should equal '"v0.0.2"'
      End

      It '[Error] T-CGC-ACT-26: version-required を消したコピーは検査と一致しない'
        _mut=$(_act_mutant_copy '/version-required: "true"/d')
        When call _act_step_with version-required security-configs "$_mut"
        The status should be success
        The output should be blank
      End

      It '[Error] T-CGC-ACT-27: security-configs に continue-on-error: true を足したコピーは検出される'
        _mut=$(ys_mutant_add_key continue-on-error security-configs true "$_ACT_YML")
        When call ys_step_value continue-on-error security-configs "$_mut"
        The status should be success
        The output should equal 'true'
      End
    End
  End
End

##
# The invalid-version contract, read from action.yml: the version reaches the
# versioned checkout unchanged and required, so a malformed or nonexistent
# version fails instead of falling back.
Describe 'T-CGC-VER: invalid version handling (static)'
  BeforeEach 'ys_mutant_setup'
  AfterEach 'ys_mutant_teardown'

  It '[Error] T-CGC-VER-01: security-configs の with.version に || によるフォールバックがない'
    When call _act_step_with version security-configs
    The output should not include '||'
  End

  It '[Error] T-CGC-VER-02: security-configs の with.version は空でも空文字リテラルでもない'
    When call _act_step_with version security-configs
    The output should not equal '""'
    The output should not be blank
  End

  It '[Error] T-CGC-VER-03: version にフォールバックを足したコピーは検出される'
    _mut=$(_act_mutant_copy "s/version: \${{ inputs.security-configs-version }}/version: \${{ inputs.security-configs-version || 'v0.0.1' }}/")
    When call _act_step_with version security-configs "$_mut"
    The output should include '||'
  End

  It '[Error] T-CGC-VER-04: security-configs の version を "" にしたコピーは検出される'
    _mut=$(_act_mutant_copy 's/version: ${{ inputs.security-configs-version }}/version: ""/')
    When call _act_step_with version security-configs "$_mut"
    The output should equal '""'
  End
End

##
# The system test job that proves invalid versions fail, read from the test
# workflow as text.
Describe 'T-CGC-WF: test-checkout-configs job in _tests_ca_composite-actions.yml (static)'
  It '[Normal] T-CGC-WF-01: job は存在し permissions は contents: read だけである'
    When call _wf_job "$_WF_JOB"
    The output should include '      contents: read'
    The output should not include 'contents: write'
    The output should not include 'id-token'
  End

  It '[Normal] T-CGC-WF-02: 既定の入力の呼び出しは $/ 形式の ca-checkout-configs である'
    When call _wf_step "$_WF_JOB" 'Test ca-checkout-configs (defaults)'
    The output should include 'uses: $/.github/actions/ca-checkout-configs'
  End

  It '[Normal] T-CGC-WF-03: 形式不正のケースは not-a-version を渡し continue-on-error: true である'
    When call _wf_step "$_WF_JOB" 'Test ca-checkout-configs (version=malformed)'
    The output should include 'continue-on-error: true'
    The output should include 'security-configs-version: not-a-version'
  End

  It '[Normal] T-CGC-WF-04: 存在しないタグのケースは v999.999.999 を渡し continue-on-error: true である'
    When call _wf_step "$_WF_JOB" 'Test ca-checkout-configs (version=nonexistent)'
    The output should include 'continue-on-error: true'
    The output should include 'security-configs-version: v999.999.999'
  End

  It '[Normal] T-CGC-WF-05: 検証 step は 2 つのケースの outcome が failure であることを要求する'
    When call _wf_step "$_WF_JOB" 'Verify invalid versions'
    The output should include 'steps.test-malformed-version.outcome'
    The output should include 'steps.test-nonexistent-version.outcome'
    The output should include '"version=malformed/outcome" "${OUTCOME_MALFORMED}" "failure"'
    The output should include '"version=nonexistent/outcome" "${OUTCOME_NONEXISTENT}" "failure"'
  End

  It '[Normal] T-CGC-WF-07: summary job は test-checkout-configs を needs に含み結果を要求する'
    When call _wf_job summary
    The output should include '      - test-checkout-configs'
    The output should include 'needs.test-checkout-configs.result'
    The output should include '"${RESULT_CHECKOUT_CONFIGS}" = "success"'
  End
End
