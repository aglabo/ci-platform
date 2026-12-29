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

##
# Print the run: body lines of one step of a job.
# @arg $1 job — job id, $2 step — step name
# @stdout the body lines (blank when the step or its run: | is absent)
_wf_step_run() {
  _wf_step "$1" "$2" | awk '
    in_run && /^      [^ ]/ { in_run = 0 }
    in_run { print }
    /^        run: \|/ { in_run = 1 }
  '
}

##
# Succeed when both steps exist in the job and the first one comes earlier.
# @arg $1 job — job id, $2 first — step name, $3 second — step name
# @return 0 when first precedes second, 1 otherwise (a missing step included)
_wf_step_precedes() {
  _wf_job "$1" | awk -v first="      - name: $2" -v second="      - name: $3" '
    $0 == first { a = NR }
    $0 == second { b = NR }
    END { exit !(a && b && a < b) }
  '
}

##
# List the jobs in the `needs` of the summary job whose result the job does not
# fully use: an env entry reading `needs.<job>.result`, a table row printing it
# and a success check setting _failed.
# @arg $1 yml — path of the workflow file (default: _WF_YML)
# @stdout one unused job id per line; `(no needs)` when the list is empty
_wf_summary_unchecked() {
  local _WF_YML="${1:-$_WF_YML}"
  local _body _job _var _count=0
  _body=$(_wf_job summary) || return 1
  while IFS= read -r _job; do
    _count=$((_count + 1))
    _var=$(sed -n "s/^ *\([A-Z0-9_]*\): \${{ needs\.${_job}\.result }}\$/\1/p" <<< "$_body")
    if [ -z "$_var" ] ||
      ! grep -qF "\$(_status \"\${${_var}}\")" <<< "$_body" ||
      ! grep -qF "[ \"\${${_var}}\" = \"success\" ] || _failed=1" <<< "$_body"; then
      echo "$_job"
    fi
  done < <(awk '
    /^    needs:/ { in_needs = 1; next }
    in_needs && /^      - / { sub(/^      - /, ""); print; next }
    { in_needs = 0 }
  ' <<< "$_body")
  [ "$_count" -gt 0 ] || echo '(no needs)'
}

##
# Write a copy of the test workflow, changed by a sed script, into the
# yaml-step temp dir. Requires: ys_mutant_setup was called.
# @arg $1 script — sed script changing the copy
# @stdout the path of the mutated copy
_wf_mutant_copy() {
  sed -e "$1" "$_WF_YML" > "${YS_MUT_DIR}/mutant-wf.yml" || return 1
  echo "${YS_MUT_DIR}/mutant-wf.yml"
}

# --- テスト本体 ---
##
# action.yml of the public composite action ca-checkout-configs.
# Static checks on the metadata, inputs, outputs and runs steps.
Describe 'T-CGC-ACTCGC: ca-checkout-configs/action.yml'
  Describe 'Given: ca-checkout-configs/action.yml is read as static text'
    Describe 'When: the top-level metadata is inspected'
      It '[Normal] T-CGC-ACTCGC-01: name は checkout-configs である'
        When call _act_top_value name
        The output should equal 'checkout-configs'
      End

      It '[Normal] T-CGC-ACTCGC-02: runs.using は composite である'
        When call _act_runs_using
        The output should equal 'composite'
      End
    End

    Describe 'When: the inputs section is inspected'
      It '[Normal] T-CGC-ACTCGC-03: inputs は repo と security-configs-version である'
        When call _act_child_names inputs
        The output should equal "$(printf 'repo\nsecurity-configs-version')"
      End

      It '[Normal] T-CGC-ACTCGC-28: repo の default の生テキストは "aglabo/global-configs" である'
        When call _act_child_raw_field inputs repo default
        The output should equal '"aglabo/global-configs"'
      End

      It '[Normal] T-CGC-ACTCGC-30: repo は required: false である'
        When call _act_child_field inputs repo required
        The output should equal 'false'
      End

      It '[Normal] T-CGC-ACTCGC-29: repo は空でない description を持つ'
        When call _act_child_field inputs repo description
        The output should not be blank
      End

      It '[Normal] T-CGC-ACTCGC-04: security-configs-version は required: false である'
        When call _act_child_field inputs security-configs-version required
        The output should equal 'false'
      End

      It '[Normal] T-CGC-ACTCGC-05: security-configs-version の default の生テキストは "v0.0.2" である'
        When call _act_child_raw_field inputs security-configs-version default
        The output should equal '"v0.0.2"'
      End

      It '[Normal] T-CGC-ACTCGC-06: security-configs-version は空でない description を持つ'
        When call _act_child_field inputs security-configs-version description
        The output should not be blank
      End
    End

    Describe 'When: the outputs section is inspected'
      It '[Normal] T-CGC-ACTCGC-07: outputs は global-configs と security-configs である'
        When call _act_child_names outputs
        The output should equal "$(printf 'global-configs\nsecurity-configs')"
      End

      It '[Normal] T-CGC-ACTCGC-08: global-configs の value は steps.global-configs の checked-out である'
        When call _act_child_field outputs global-configs value
        The output should equal '${{ steps.global-configs.outputs.checked-out }}'
      End

      It '[Normal] T-CGC-ACTCGC-09: security-configs の value は steps.security-configs の checked-out である'
        When call _act_child_field outputs security-configs value
        The output should equal '${{ steps.security-configs.outputs.checked-out }}'
      End
    End

    Describe 'When: the runs steps are inspected'
      It '[Normal] T-CGC-ACTCGC-10: runs.steps の name はファイル順に global-configs, security-configs である'
        When call _act_step_names
        The output should equal "$_ACT_STEP_NAMES"
      End

      It '[Normal] T-CGC-ACTCGC-11: uses: を持つ step は 2 つとも _ca-checkout-repos である'
        When call _act_uses_steps
        The output should equal "$_ACT_STEP_NAMES"
      End

      It '[Normal] T-CGC-ACTCGC-12: global-configs の uses は $/ 形式の _ca-checkout-repos である'
        When call ys_step_value uses global-configs "$_ACT_YML"
        The output should equal "$_ACT_REPOS_USES"
      End

      It '[Normal] T-CGC-ACTCGC-13: security-configs の uses は $/ 形式の _ca-checkout-repos である'
        When call ys_step_value uses security-configs "$_ACT_YML"
        The output should equal "$_ACT_REPOS_USES"
      End
    End

    Describe 'When: the global-configs (latest) step with: is inspected'
      It '[Normal] T-CGC-ACTCGC-14: with.repo は ${{ inputs.repo }} である'
        When call _act_step_with repo global-configs
        The output should equal '${{ inputs.repo }}'
      End

      It '[Normal] T-CGC-ACTCGC-15: with.version は空文字 "" である (デフォルトブランチ)'
        When call _act_step_with version global-configs
        The output should equal '""'
      End

      It '[Normal] T-CGC-ACTCGC-16: with.path は configs/global-configs である'
        When call _act_step_with path global-configs
        The output should equal 'configs/global-configs'
      End

      It '[Error] T-CGC-ACTCGC-17: with.version-required を持たない (version は任意)'
        When call _act_step_with version-required global-configs
        The status should be success
        The output should be blank
      End
    End

    Describe 'When: the security-configs (versioned) step with: is inspected'
      It '[Normal] T-CGC-ACTCGC-18: with.repo は ${{ inputs.repo }} である'
        When call _act_step_with repo security-configs
        The output should equal '${{ inputs.repo }}'
      End

      It '[Normal] T-CGC-ACTCGC-19: with.version は ${{ inputs.security-configs-version }} である'
        When call _act_step_with version security-configs
        The output should equal '${{ inputs.security-configs-version }}'
      End

      It '[Normal] T-CGC-ACTCGC-20: with.version-required は "true" である'
        When call _act_step_with version-required security-configs
        The output should equal '"true"'
      End

      It '[Normal] T-CGC-ACTCGC-21: with.path は configs/security-configs である'
        When call _act_step_with path security-configs
        The output should equal 'configs/security-configs'
      End
    End

    Describe 'When: the steps are checked for unsafe settings'
      It '[Error] T-CGC-ACTCGC-22: global-configs に continue-on-error キーがない'
        When call ys_step_has_key continue-on-error global-configs "$_ACT_YML"
        The status should equal 1
      End

      It '[Error] T-CGC-ACTCGC-23: security-configs に continue-on-error キーがない'
        When call ys_step_has_key continue-on-error security-configs "$_ACT_YML"
        The status should equal 1
      End

      It '[Error] T-CGC-ACTCGC-24: どちらの step にも with.token がない'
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
      It '[Error] T-CGC-ACTCGC-25: default を v0.0.1 に変えたコピーは default の検査と一致しない'
        _mut=$(_act_mutant_copy 's/default: "v0.0.2"/default: "v0.0.1"/')
        When call _act_default_of "$_mut"
        The output should not equal '"v0.0.2"'
        The output should equal '"v0.0.1"'
      End

      It '[Error] T-CGC-ACTCGC-26: version-required を消したコピーは検査と一致しない'
        _mut=$(_act_mutant_copy '/version-required: "true"/d')
        When call _act_step_with version-required security-configs "$_mut"
        The status should be success
        The output should be blank
      End

      It '[Error] T-CGC-ACTCGC-27: security-configs に continue-on-error: true を足したコピーは検出される'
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
Describe 'T-CGC-VERCGC: invalid version handling (static)'
  BeforeEach 'ys_mutant_setup'
  AfterEach 'ys_mutant_teardown'

  It '[Error] T-CGC-VERCGC-01: security-configs の with.version に || によるフォールバックがない'
    When call _act_step_with version security-configs
    The output should not include '||'
  End

  It '[Error] T-CGC-VERCGC-02: security-configs の with.version は空でも空文字リテラルでもない'
    When call _act_step_with version security-configs
    The output should not equal '""'
    The output should not be blank
  End

  It '[Error] T-CGC-VERCGC-03: version にフォールバックを足したコピーは検出される'
    _mut=$(_act_mutant_copy "s/version: \${{ inputs.security-configs-version }}/version: \${{ inputs.security-configs-version || 'v0.0.1' }}/")
    When call _act_step_with version security-configs "$_mut"
    The output should include '||'
  End

  It '[Error] T-CGC-VERCGC-04: security-configs の version を "" にしたコピーは検出される'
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

  It '[Normal] T-CGC-WF-08: 既定以外の repo のケースは actions/checkout と v7.0.1 を渡す'
    When call _wf_step "$_WF_JOB" 'Test ca-checkout-configs (repo=actions/checkout)'
    The output should include 'uses: $/.github/actions/ca-checkout-configs'
    The output should include 'repo: actions/checkout'
    The output should include 'security-configs-version: v7.0.1'
    The output should include "if: steps.checkout.outcome == 'success'"
  End

  It '[Normal] T-CGC-WF-09: 既定以外の repo の検証 step は両方の出力が指定 repo を指すことを要求する'
    When call _wf_step "$_WF_JOB" 'Verify non-default repo'
    The output should include "if: steps.test-custom-repo.outcome == 'success'"
    The output should include 'steps.test-custom-repo.outputs.global-configs'
    The output should include 'steps.test-custom-repo.outputs.security-configs'
    The output should include 'actions/checkout@latest / configs/global-configs'
    The output should include 'actions/checkout@v7.0.1 / configs/security-configs'
  End

  It '[Normal] T-CGC-WF-13: 既定以外の repo の検証 step は両方の取得元 URL と security-configs の HEAD を照合する'
    When call _wf_step_run "$_WF_JOB" 'Verify non-default repo'
    The output should include 'for _dir in configs/global-configs configs/security-configs; do'
    The output should include 'git -C "${_dir}" remote get-url origin'
    The output should include '"https://github.com/actions/checkout"'
    # peeled line for an annotated tag, the tag line itself for a lightweight one
    The output should include 'git ls-remote https://github.com/actions/checkout "refs/tags/v7.0.1" "refs/tags/v7.0.1^{}"'
    The output should include 'git -C configs/security-configs rev-parse HEAD'
    The output should include '"security-configs HEAD"'
  End

  It '[Normal] T-CGC-WF-14: 自リポジトリのケースは github.repository と v0.10.0 を渡し aglabo/ci-platform でだけ動く'
    When call _wf_step "$_WF_JOB" 'Test ca-checkout-configs (repo=own)'
    The output should include 'uses: $/.github/actions/ca-checkout-configs'
    The output should include 'repo: ${{ github.repository }}'
    The output should include 'security-configs-version: v0.10.0'
    The output should include "if: steps.checkout.outcome == 'success' && github.repository == 'aglabo/ci-platform'"
  End

  It '[Normal] T-CGC-WF-15: 自リポジトリの検証 step は global-configs の HEAD が呼び出し前後どちらかの default branch の HEAD であることを要求する'
    When call _wf_step "$_WF_JOB" 'Verify own repo'
    The output should include "if: steps.test-own-repo.outcome == 'success' && github.repository == 'aglabo/ci-platform'"
    The output should include 'DEFAULT_BRANCH: ${{ github.event.repository.default_branch }}'
    The output should include 'HEAD_BEFORE: ${{ steps.default-head.outputs.sha }}'
    The output should include '"refs/heads/${DEFAULT_BRANCH}"'
    The output should include 'git -C configs/global-configs rev-parse HEAD'
    The output should include '[[ "${_actual}" == "${HEAD_BEFORE}" ]]'
    The output should include '"global-configs HEAD" "${_actual}" "${_expected}"'
  End

  It '[Normal] T-CGC-WF-22: 自リポジトリの検証 step は security-configs の HEAD が v0.10.0 タグの peeled commit であることを要求する'
    When call _wf_step_run "$_WF_JOB" 'Verify own repo'
    The output should include 'git ls-remote "https://github.com/${GITHUB_REPOSITORY}" "refs/tags/v0.10.0" "refs/tags/v0.10.0^{}"'
    The output should include 'END { print (peeled != "" ? peeled : plain) }'
    The output should include 'git -C configs/security-configs rev-parse HEAD'
    The output should include '"security-configs HEAD" "${_actual}" "${_expected}"'
  End

  It '[Error] T-CGC-WF-16: 自リポジトリの 2 つの step の run に ${{ }} の直接展開がない'
    _runs() {
      _wf_step_run "$_WF_JOB" 'Record default branch HEAD'
      _wf_step_run "$_WF_JOB" 'Verify own repo'
    }
    When call _runs
    The output should include 'GITHUB_OUTPUT'
    The output should include '"global-configs HEAD"'
    The output should not include '${{'
  End

  It '[Normal] T-CGC-WF-20: default branch の HEAD は自リポジトリの呼び出しより前に記録する'
    When call _wf_step "$_WF_JOB" 'Record default branch HEAD'
    The output should include 'id: default-head'
    The output should include 'DEFAULT_BRANCH: ${{ github.event.repository.default_branch }}'
    The output should include '"refs/heads/${DEFAULT_BRANCH}"'
    The output should include 'echo "sha=${_sha}" >> "${GITHUB_OUTPUT}"'
    Assert _wf_step_precedes "$_WF_JOB" 'Record default branch HEAD' 'Test ca-checkout-configs (repo=own)'
  End

  It '[Edge] T-CGC-WF-21: default branch の HEAD の記録は aglabo/ci-platform でだけ動く'
    When call _wf_step "$_WF_JOB" 'Record default branch HEAD'
    The output should include "if: steps.checkout.outcome == 'success' && github.repository == 'aglabo/ci-platform'"
  End

  It '[Error] T-CGC-WF-10: 空バージョンのケースは "" を渡し continue-on-error: true である'
    When call _wf_step "$_WF_JOB" 'Test ca-checkout-configs (version=empty)'
    The output should include 'uses: $/.github/actions/ca-checkout-configs'
    The output should include 'security-configs-version: ""'
    The output should include 'continue-on-error: true'
    The output should include "if: steps.checkout.outcome == 'success'"
  End

  It '[Error] T-CGC-WF-11: 検証 step は空バージョンのケースの outcome が failure であることを要求する'
    When call _wf_step "$_WF_JOB" 'Verify invalid versions'
    The output should include 'steps.test-empty-version.outcome'
    The output should include '"version=empty/outcome" "${OUTCOME_EMPTY}" "failure"'
  End

  It '[Edge] T-CGC-WF-12: 既定以外の repo の呼び出しは既定の呼び出しの検証より後にある'
    When call _wf_step_precedes "$_WF_JOB" 'Verify checkouts and outputs' 'Test ca-checkout-configs (repo=actions/checkout)'
    The status should be success
  End

  # the own-repo call overwrites configs/: after the actions/checkout verification
  It '[Edge] T-CGC-WF-17: 自リポジトリの呼び出しは既定以外の repo の検証より後にある'
    When call _wf_step_precedes "$_WF_JOB" 'Verify non-default repo' 'Test ca-checkout-configs (repo=own)'
    The status should be success
  End

  It '[Error] T-CGC-WF-18: summary job は needs のすべての job の結果を読み、表に出し、success を要求する'
    When call _wf_summary_unchecked
    The status should be success
    The output should be blank
  End

  Describe 'Given: a mutated temporary copy of the workflow'
    BeforeEach 'ys_mutant_setup'
    AfterEach 'ys_mutant_teardown'

    It '[Error] T-CGC-WF-19: success の検査を 1 つ消したコピーではその job が検出される'
      _mut=$(_wf_mutant_copy '/"${RESULT_CHECKOUT_CONFIGS}" = "success"/d')
      When call _wf_summary_unchecked "$_mut"
      The output should equal 'test-checkout-configs'
    End
  End
End
