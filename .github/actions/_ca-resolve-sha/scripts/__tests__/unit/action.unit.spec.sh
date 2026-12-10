#!/usr/bin/env bash
# src: .github/actions/_ca-resolve-sha/scripts/__tests__/unit/action.unit.spec.sh
# @(#) : static checks for _ca-resolve-sha/action.yml
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash

# Test suite for action.yml
# Module: composite-action/resolve-sha (test_scope RS)
# Target: _ca-resolve-sha/action.yml (static checks, DR-27)

# --- テスト基盤 ---
# (ShellSpec DSL: Describe / Context / It / When / The)

# --- テスト対象 ---
# The YAML is read, not executed: no Include
_ACT_YML="${SHELLSPEC_PROJECT_ROOT}/.github/actions/_ca-resolve-sha/action.yml"

# --- ヘルパー ---
# (none)

# --- 内部ヘルパー ---
# 定数
# The 10 step env vars required by REQ-C-006; used by T-RS-ACTRS-01 and
# T-RS-ACTRS-04
_ACT_ENV_VARS="GITHUB_EVENT_NAME GITHUB_REF GITHUB_EVENT_DELETED GITHUB_BEFORE_SHA GITHUB_AFTER_SHA GITHUB_BASE_SHA GITHUB_HEAD_SHA INPUT_COMMIT_COUNT INPUT_BEFORE_SHA INPUT_AFTER_SHA"
# The expected outputs names, sorted, one per line; used by T-RS-ACTRS-02
_ACT_OUTPUT_NAMES="after-sha
before-sha
resolution"
# BRE matching the entry script in a step's run command; used by T-RS-ACTRS-04
_ACT_SCRIPT_RE='scripts/resolve-sha\.sh'
# Expected before-sha / after-sha contracts, one per line; used by T-RS-ACTRS-07
_ACT_SHA_INPUT_CONTRACTS='before-sha required=false default=""
after-sha required=false default=""'
# Expected `KEY: ${{ expr }}` env lines of the step running resolve-sha.sh,
# sorted (LC_ALL=C); each env var reads exactly this expression. Used by
# T-RS-ACTRS-08
_ACT_ENV_MAP='GITHUB_AFTER_SHA: ${{ github.sha }}
GITHUB_BASE_SHA: ${{ github.event.pull_request.base.sha }}
GITHUB_BEFORE_SHA: ${{ github.event.before }}
GITHUB_EVENT_DELETED: ${{ github.event.deleted }}
GITHUB_EVENT_NAME: ${{ github.event_name }}
GITHUB_HEAD_SHA: ${{ github.event.pull_request.head.sha }}
GITHUB_REF: ${{ github.ref }}
INPUT_AFTER_SHA: ${{ inputs.after-sha }}
INPUT_BEFORE_SHA: ${{ inputs.before-sha }}
INPUT_COMMIT_COUNT: ${{ inputs.commit-count }}'
# Expected `<output>: <value>` lines of the outputs section, sorted (LC_ALL=C);
# each output reads exactly this step output. Used by T-RS-ACTRS-09
_ACT_OUTPUT_MAP='after-sha: ${{ steps.resolve-sha.outputs.after_sha }}
before-sha: ${{ steps.resolve-sha.outputs.before_sha }}
resolution: ${{ steps.resolve-sha.outputs.resolution }}'

# 関数
##
# Print the body of one top-level section of action.yml (the lines after
# `<key>:` up to, not including, the next top-level key). Comment lines and
# blank lines inside the section are kept.
# Requires: none (reads _ACT_YML).
# @arg $1 key — top-level key name (e.g. runs, inputs)
# @stdout the section body lines
# @return 0 on success, 1 when action.yml does not exist
_act_section() {
  [ -f "$_ACT_YML" ] || return 1
  awk -v key="$1" '
    /^[^ #]/ { in_section = ($0 ~ ("^" key ":")); next }
    in_section { print }
  ' "$_ACT_YML"
}

##
# Count the steps (`    - ` list items) of the runs section.
# Requires: none (reads _ACT_YML).
# @stdout the number of steps
# @return 0 on success, 1 when action.yml does not exist
_act_step_count() {
  [ -f "$_ACT_YML" ] || return 1
  _act_section runs | awk '/^    - / { n++ } END { print n + 0 }'
}

##
# Print the lines of the n-th step (1-based) of the runs section, from its
# `    - ` line up to, not including, the next step or the end of the section.
# Requires: none (reads _ACT_YML).
# @arg $1 n — step index, starting at 1
# @stdout the step lines
# @return 0 on success, 1 when action.yml does not exist
_act_step() {
  [ -f "$_ACT_YML" ] || return 1
  _act_section runs | awk -v want="$1" '
    /^    - / { idx++; cur = (idx == want) }
    /[^ ]/ { match($0, /^ */); if (RLENGTH <= 4 && $0 !~ /^    - /) cur = 0 }
    cur { print }
  '
}

##
# Print the `env:` mapping of the n-th step of the runs section as
# `KEY: value` lines, one per direct child of `env:` (8-space indent), with
# the indentation and trailing blanks removed and the value kept verbatim.
# Requires: none (reads _ACT_YML).
# @arg $1 n — step index, starting at 1
# @stdout the env lines in file order
# @return 0 on success, 1 when action.yml does not exist
_act_step_env_map() {
  [ -f "$_ACT_YML" ] || return 1
  _act_step "$1" | awk '
    /^(    - |      )env:[ ]*$/ { in_env = 1; next }
    in_env && /^        [A-Za-z_][A-Za-z0-9_]*:/ {
      sub(/^        /, ""); sub(/[ ]+$/, ""); print; next
    }
    in_env && /[^ ]/ { match($0, /^ */); if (RLENGTH < 8) in_env = 0 }
  '
}

##
# Print the keys of the `env:` mapping of the n-th step of the runs section,
# one per line. Only direct children of `env:` (8-space indent) are printed
# (the keys of _act_step_env_map).
# Requires: none (reads _ACT_YML).
# @arg $1 n — step index, starting at 1
# @stdout the env var names
# @return 0 on success, 1 when action.yml does not exist
_act_step_env_keys() {
  [ -f "$_ACT_YML" ] || return 1
  _act_step_env_map "$1" | sed 's/:.*//'
}

##
# Run a command once for every step of the runs section, in file order,
# passing the 1-based step index as its last argument.
# Requires: none (reads _ACT_YML).
# @arg $@ command — function name and leading arguments (e.g. _act_step_run)
# @stdout the concatenated output of the command for all steps
# @return 0 on success, 1 when action.yml does not exist or the command fails
_act_each_step() {
  [ -f "$_ACT_YML" ] || return 1
  local _count _i
  _count=$(_act_step_count) || return 1
  _i=1
  while [ "$_i" -le "$_count" ]; do
    "$@" "$_i" || return 1
    _i=$((_i + 1))
  done
}

##
# Print each name of _ACT_ENV_VARS that no step of the runs section maps in
# its `env:`, one per line.
# Requires: none (reads _ACT_YML).
# @stdout the missing env var names (blank when all are present)
# @return 0 on success, 1 when action.yml does not exist
_act_missing_env_vars() {
  [ -f "$_ACT_YML" ] || return 1
  local _keys _var
  _keys=$(_act_each_step _act_step_env_keys) || return 1
  for _var in $_ACT_ENV_VARS; do
    printf '%s
' "$_keys" | grep -qx "$_var" || echo "$_var"
  done
}

##
# Print the direct child key names (2-space indent) of one top-level section
# of action.yml, one per line, in file order.
# Requires: none (reads _ACT_YML).
# @arg $1 key — top-level key name (e.g. inputs, outputs)
# @stdout the child key names
# @return 0 on success, 1 when action.yml does not exist
_act_child_names() {
  [ -f "$_ACT_YML" ] || return 1
  _act_section "$1" | sed -n 's/^  \([^ #][^:]*\):.*$/\1/p'
}

##
# Print the names under the top-level `outputs` section, sorted, one per line.
# Requires: none (reads _ACT_YML).
# @stdout the sorted output names
# @return 0 on success, 1 when action.yml does not exist
_act_output_names() {
  [ -f "$_ACT_YML" ] || return 1
  _act_child_names outputs | LC_ALL=C sort
}

##
# Print the `id:` of every step of the runs section, one per line, in file
# order. Both `    - id: x` and `      id: x` forms are read; quotes are removed.
# Requires: none (reads _ACT_YML).
# @stdout the step IDs
# @return 0 on success, 1 when action.yml does not exist
_act_step_ids() {
  [ -f "$_ACT_YML" ] || return 1
  _act_section runs | awk '
    /^(    - |      )id:/ {
      sub(/^ *(- )?id:[ ]*/, ""); gsub(/["'\'']/, ""); sub(/[ ]+$/, ""); print
    }
  '
}

##
# Print each step ID referenced as `steps.<id>.` by a `value:` of the top-level
# outputs section that no step of the runs section declares, sorted and unique,
# one per line.
# Requires: none (reads _ACT_YML).
# @stdout the dangling step IDs (blank when every reference resolves)
# @return 0 on success, 1 when action.yml does not exist
_act_dangling_output_refs() {
  [ -f "$_ACT_YML" ] || return 1
  local _ids _ref
  _ids=$(_act_step_ids) || return 1
  _act_section outputs | awk '
    /^    value:/ {
      while (match($0, /steps\.[A-Za-z0-9_-]+\./)) {
        print substr($0, RSTART + 6, RLENGTH - 7)
        $0 = substr($0, RSTART + RLENGTH)
      }
    }
  ' | LC_ALL=C sort -u | while IFS= read -r _ref; do
    printf '%s\n' "$_ids" | grep -qxF "$_ref" || echo "$_ref"
  done
}

##
# Print the `run:` command of the n-th step of the runs section. Both
# `    - run: x` and `      run: x` forms are read; for a block scalar
# (`run: |` / `run: >`) the body lines are printed with indentation removed.
# Requires: none (reads _ACT_YML).
# @arg $1 n — step index, starting at 1
# @stdout the run command lines (blank when the step has no run)
# @return 0 on success, 1 when action.yml does not exist
_act_step_run() {
  [ -f "$_ACT_YML" ] || return 1
  _act_step "$1" | awk '
    in_block && /[^ ]/ {
      match($0, /^ */); if (RLENGTH <= 6) exit
      sub(/^ +/, ""); print; next
    }
    /^(    - |      )run:/ {
      sub(/^ *(- )?run:[ ]*/, ""); sub(/[ ]+$/, "")
      if ($0 ~ /^[|>][-+]?$/) { in_block = 1; next }
      print; exit
    }
  '
}

##
# Succeed when the first step of the runs section whose `env:` maps every name
# of _ACT_ENV_VARS has a `run:` command matching _ACT_SCRIPT_RE.
# Requires: none (reads _ACT_YML).
# @stdout none
# @return 0 when that step runs the entry script; 1 when no step maps all the
#         env vars, its run does not match, or action.yml does not exist
_act_env_step_runs_script() {
  [ -f "$_ACT_YML" ] || return 1
  local _count _i _keys _complete _var
  _count=$(_act_step_count) || return 1
  _i=1
  while [ "$_i" -le "$_count" ]; do
    _keys=$(_act_step_env_keys "$_i")
    _complete=1
    for _var in $_ACT_ENV_VARS; do
      printf '%s\n' "$_keys" | grep -qx "$_var" || _complete=0
    done
    if [ "$_complete" -eq 1 ]; then
      _act_step_run "$_i" | grep -q "$_ACT_SCRIPT_RE"
      return
    fi
    _i=$((_i + 1))
  done
  return 1
}

##
# Print the `run:` command lines of every step of the runs section, in file
# order. Only run content is printed, so `${{` in `env:` / `outputs` is not
# included.
# Requires: none (reads _ACT_YML).
# @stdout the run command lines of all steps (blank when no step has a run)
# @return 0 on success, 1 when action.yml does not exist
_act_all_runs() {
  [ -f "$_ACT_YML" ] || return 1
  _act_each_step _act_step_run
}

##
# Print the body of one direct child (2-space indent) of a top-level section
# of action.yml: the lines after `  <name>:` up to, not including, the next
# direct child or the end of the section.
# Requires: none (reads _ACT_YML).
# @arg $1 key — top-level key name (e.g. inputs, outputs)
# @arg $2 name — child key name (e.g. commit-count)
# @stdout the child block body lines (blank when the child is absent)
# @return 0 on success, 1 when action.yml does not exist
_act_child_block() {
  [ -f "$_ACT_YML" ] || return 1
  _act_section "$1" | awk -v name="$2" '
    /^  [^ #]/ { in_child = ($0 ~ ("^  " name ":")); next }
    in_child { print }
  '
}

##
# Print the contract of one input of the top-level inputs section as
# `<name> required=<value> default=<value>`, values verbatim (quotes kept),
# read only from that input's own block.
# Requires: none (reads _ACT_YML).
# @arg $1 name — input name (e.g. commit-count)
# @stdout the contract line
# @return 0 on success, 1 when action.yml does not exist
_act_input_contract() {
  [ -f "$_ACT_YML" ] || return 1
  local _block _required _default
  _block=$(_act_child_block inputs "$1") || return 1
  _required=$(printf '%s\n' "$_block" | sed -n 's/^    required:[ ]*\(.*[^ ]\)[ ]*$/\1/p')
  _default=$(printf '%s\n' "$_block" | sed -n 's/^    default:[ ]*\(.*[^ ]\)[ ]*$/\1/p')
  echo "$1 required=${_required} default=${_default}"
}

##
# Print the contracts of the two SHA override inputs, before-sha then
# after-sha, one per line, via _act_input_contract; used by T-RS-ACTRS-07.
# Requires: none (reads _ACT_YML).
# @stdout the two contract lines
# @return 0 on success, 1 when action.yml does not exist
_act_sha_input_contracts() {
  [ -f "$_ACT_YML" ] || return 1
  _act_input_contract before-sha || return 1
  _act_input_contract after-sha
}

##
# Print the env mapping (_act_step_env_map) of the first step of the runs
# section whose `run:` matches _ACT_SCRIPT_RE, sorted (LC_ALL=C); used by
# T-RS-ACTRS-08.
# Requires: none (reads _ACT_YML).
# @stdout the sorted `KEY: value` env lines of that step
# @return 0 on success, 1 when no step runs the entry script or action.yml
#         does not exist
_act_script_step_env_map() {
  [ -f "$_ACT_YML" ] || return 1
  local _count _i
  _count=$(_act_step_count) || return 1
  _i=1
  while [ "$_i" -le "$_count" ]; do
    if _act_step_run "$_i" | grep -q "$_ACT_SCRIPT_RE"; then
      _act_step_env_map "$_i" | LC_ALL=C sort
      return
    fi
    _i=$((_i + 1))
  done
  return 1
}

##
# Print each output of the top-level outputs section as `<name>: <value>`,
# the value read verbatim from the `    value:` line of that output's own
# block, sorted (LC_ALL=C); used by T-RS-ACTRS-09.
# Requires: none (reads _ACT_YML).
# @stdout the sorted output mapping lines
# @return 0 on success, 1 when action.yml does not exist
_act_output_map() {
  [ -f "$_ACT_YML" ] || return 1
  _act_section outputs | awk '
    /^  [^ #][^:]*:/ { name = $0; sub(/^  /, "", name); sub(/:.*/, "", name); next }
    /^    value:/ { v = $0; sub(/^    value:[ ]*/, "", v); sub(/[ ]+$/, "", v); print name ": " v }
  ' | LC_ALL=C sort
}

# --- テスト本体 ---
##
# action.yml of the internal composite action _ca-resolve-sha.
# Static checks on the YAML sections, extracted section by section (DR-27).
# Test IDs: T-RS-ACTRS-01 .. T-RS-ACTRS-09
Describe 'T-RS-ACTRS: action.yml'
  ##
  # Mapping of inputs / outputs / step env vars.
  # Verifies the step env passes every variable resolve-sha.sh reads
  # (REQ-C-006) in the same step whose run executes resolve-sha.sh, and the
  # outputs section declares exactly the three kebab-case outputs, each
  # referencing a step ID that exists in the runs section; each env var of
  # that step reads exactly its expected `${{ }}` expression and each output
  # reads exactly its matching step output.
  # Test IDs: T-RS-ACTRS-01 .. T-RS-ACTRS-04, T-RS-ACTRS-08 .. T-RS-ACTRS-09
  Describe '入出力と環境変数の対応付け'
    Context 'When: 正常系'
      It '[Normal] T-RS-ACTRS-01: REQ-C-006 の 10 個の環境変数がそろっている'
        When call _act_missing_env_vars
        The status should be success
        The output should be blank
      End

      It '[Normal] T-RS-ACTRS-02: outputs は kebab-case の 3 つである'
        When call _act_output_names
        The output should equal "$_ACT_OUTPUT_NAMES"
      End

      It '[Normal] T-RS-ACTRS-03: outputs の値は実在する step ID を参照している'
        When call _act_dangling_output_refs
        The status should be success
        The output should be blank
      End

      It '[Normal] T-RS-ACTRS-04: 環境変数は run を持つ同じ step にある'
        When call _act_env_step_runs_script
        The status should be success
      End

      It '[Normal] T-RS-ACTRS-08: resolve-sha.sh を実行する step の環境変数はそれぞれ対応する式を読む'
        When call _act_script_step_env_map
        The status should be success
        The output should equal "$_ACT_ENV_MAP"
      End

      It '[Normal] T-RS-ACTRS-09: outputs はそれぞれ同名の step 出力を読む'
        When call _act_output_map
        The status should be success
        The output should equal "$_ACT_OUTPUT_MAP"
      End
    End
  End

  ##
  # Script injection prevention (REQ-C-001).
  # Verifies no step's run content contains a `${{` expression; expressions
  # are passed through env: instead, so `${{` in env: / outputs is legitimate.
  # Test IDs: T-RS-ACTRS-05
  Describe 'スクリプトインジェクションの防止'
    Context 'When: 異常系'
      It '[Error] T-RS-ACTRS-05: run の中に式展開が無い'
        When call _act_all_runs
        The status should be success
        The output should be present
        The output should not include '${{'
      End
    End
  End

  ##
  # Default values of the inputs (REQ-C-006).
  # Verifies each input's required / default, read only from that input's own
  # block inside the top-level inputs section, so a value in another input
  # block or another section does not satisfy the check.
  # Test IDs: T-RS-ACTRS-06 .. T-RS-ACTRS-07
  Describe '入力の既定値'
    Context 'When: エッジケース'
      It '[Edge] T-RS-ACTRS-06: commit-count の既定値は "1"'
        When call _act_input_contract commit-count
        The output should equal 'commit-count required=false default="1"'
      End

      It '[Edge] T-RS-ACTRS-07: before-sha / after-sha の既定値は空'
        When call _act_sha_input_contracts
        The output should equal "$_ACT_SHA_INPUT_CONTRACTS"
      End
    End
  End
End
