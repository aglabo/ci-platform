#!/usr/bin/env bash
# src: .github/actions/ca-setup-repo/scripts/__tests__/unit/action.unit.spec.sh
# @(#) : static checks for ca-setup-repo/action.yml (checkout-info wiring)
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash

# Test suite for action.yml
# Module: composite-action/setup-tool-repo (test_scope SR)
# Target: ca-setup-repo/action.yml (static checks)

# --- テスト基盤 ---
# (ShellSpec DSL: Describe / Context / It / When / The)

# --- テスト対象 ---
# The YAML is read, not executed: no Include
_ACT_YML="${SHELLSPEC_PROJECT_ROOT}/.github/actions/ca-setup-repo/action.yml"

# --- 内部ヘルパー ---
# 定数
# The expected step names, in order, space separated; used by the step order case
_ACT_STEP_ORDER='validate-inputs check-existing-repo checkout-repo checkout-info setup-pnpm setup-node validate-repo-structure install-packages verify-and-add-path'
# The expected outputs names, sorted, one per line; used by the outputs set case
_ACT_OUTPUT_NAMES="dir-name
repo-name
sha"

# 関数
##
# Print the body of one top-level section of a YAML file (the lines after
# `<key>:` up to, not including, the next top-level key).
# @arg $1 yml — path of the YAML file
# @arg $2 key — top-level key name (e.g. runs, outputs)
# @stdout the section body lines
# @return 0 on success, 1 when the file does not exist
_act_section() {
  [ -f "$1" ] || return 1
  awk -v key="$2" '
    /^[^ #]/ { in_section = ($0 ~ ("^" key ":")); next }
    in_section { print }
  ' "$1"
}

##
# Print the `name:` of every step of the runs section, space separated, in
# file order. Both `    - name: x` and `      name: x` forms are read.
# @arg $1 yml — path of the YAML file (default: _ACT_YML)
# @stdout the step names on one line
# @return 0 on success, 1 when the file does not exist
_act_step_names() {
  local _yml="${1:-$_ACT_YML}"
  [ -f "$_yml" ] || return 1
  _act_section "$_yml" runs | awk '
    /^(    - |      )name:/ {
      sub(/^ *(- )?name:[ ]*/, ""); gsub(/["\047]/, ""); sub(/[ ]+$/, "")
      names = (names == "" ? $0 : names " " $0)
    }
    END { print names }
  '
}

##
# Print the lines of the step of the runs section whose `id:` equals the
# given ID, from its `    - ` line up to, not including, the next step or the
# end of the section.
# @arg $1 yml — path of the YAML file
# @arg $2 id — step ID (e.g. checkout-info)
# @stdout the step lines (blank when no step has the ID)
# @return 0 on success, 1 when the file does not exist
_act_step_by_id() {
  [ -f "$1" ] || return 1
  _act_section "$1" runs | awk -v want="$2" '
    function flush() { if (hit) printf "%s", buf; buf = ""; hit = 0 }
    /^    - / { flush() }
    /^    [^ -]/ { flush(); next }
    /^(    - |      )id:/ {
      v = $0; sub(/^ *(- )?id:[ ]*/, "", v); gsub(/["\047]/, "", v); sub(/[ ]+$/, "", v)
      if (v == want) hit = 1
    }
    { buf = buf $0 "\n" }
    END { flush() }
  '
}

##
# Print the `run:` command of the step with the given ID. Both
# `    - run: x` and `      run: x` forms are read; for a block scalar
# (`run: |` / `run: >`) the body lines are printed with indentation removed.
# @arg $1 id — step ID (e.g. checkout-info)
# @arg $2 yml — path of the YAML file (default: _ACT_YML)
# @stdout the run command lines (blank when the step has no run)
# @return 0 on success, 1 when the file does not exist
_act_step_run() {
  local _yml="${2:-$_ACT_YML}"
  [ -f "$_yml" ] || return 1
  _act_step_by_id "$_yml" "$1" | awk '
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
# Print the `shell:` value of the step with the given ID, quotes removed.
# Requires: none (reads _ACT_YML).
# @arg $1 id — step ID (e.g. checkout-info)
# @stdout the shell name (blank when the step has no shell)
# @return 0 on success, 1 when action.yml does not exist
_act_step_shell() {
  [ -f "$_ACT_YML" ] || return 1
  _act_step_by_id "$_ACT_YML" "$1" | awk '
    /^(    - |      )shell:/ {
      sub(/^ *(- )?shell:[ ]*/, ""); gsub(/["\047]/, ""); sub(/[ ]+$/, ""); print
    }
  '
}

##
# Print one env var of the step with the given ID as `KEY: value`, the value
# kept verbatim (only direct children of `env:`, 8-space indent).
# Requires: none (reads _ACT_YML).
# @arg $1 id — step ID (e.g. checkout-info)
# @arg $2 key — env var name (e.g. INPUT_REPO)
# @stdout the `KEY: value` line (blank when the step does not map the var)
# @return 0 on success, 1 when action.yml does not exist
_act_step_env_line() {
  [ -f "$_ACT_YML" ] || return 1
  _act_step_by_id "$_ACT_YML" "$1" | awk -v key="$2" '
    /^(    - |      )env:[ ]*$/ { in_env = 1; next }
    in_env && /^        [A-Za-z_][A-Za-z0-9_]*:/ {
      sub(/^        /, ""); sub(/[ ]+$/, "")
      if ($0 ~ ("^" key ":")) print
      next
    }
    in_env && /[^ ]/ { match($0, /^ */); if (RLENGTH < 8) in_env = 0 }
  '
}

##
# Print the names under the top-level `outputs` section (2-space indent),
# sorted, one per line.
# Requires: none (reads _ACT_YML).
# @stdout the sorted output names
# @return 0 on success, 1 when action.yml does not exist
_act_output_names() {
  [ -f "$_ACT_YML" ] || return 1
  _act_section "$_ACT_YML" outputs | sed -n 's/^  \([^ #][^:]*\):.*$/\1/p' | LC_ALL=C sort
}

##
# Print the body of one direct child (2-space indent) of the top-level
# outputs section: the lines after `  <name>:` up to, not including, the next
# direct child or the end of the section.
# @arg $1 yml — path of the YAML file
# @arg $2 name — output name (e.g. repo-name)
# @stdout the output block body lines (blank when the output is absent)
# @return 0 on success, 1 when the file does not exist
_act_output_block() {
  [ -f "$1" ] || return 1
  _act_section "$1" outputs | awk -v name="$2" '
    /^  [^ #]/ { in_child = ($0 ~ ("^  " name ":")); next }
    in_child { print }
  '
}

##
# Print one output of the top-level outputs section as `<name>: <value>`, the
# value read verbatim from the `    value:` line of that output's own block.
# Requires: none (reads _ACT_YML).
# @arg $1 name — output name (e.g. repo-name)
# @stdout the mapping line (blank when the output has no value line)
# @return 0 on success, 1 when action.yml does not exist
_act_output_line() {
  [ -f "$_ACT_YML" ] || return 1
  _act_output_block "$_ACT_YML" "$1" | awk -v name="$1" '
    /^    value:/ { v = $0; sub(/^    value:[ ]*/, "", v); sub(/[ ]+$/, "", v); print name ": " v }
  '
}

##
# Print each output of the top-level outputs section whose own block has no
# non-empty `    description:` line (an empty string `""` / `''` counts as
# missing), sorted, one per line.
# Requires: none (reads _ACT_YML).
# @stdout the output names lacking a description (blank when all have one)
# @return 0 on success, 1 when action.yml does not exist
_act_outputs_without_description() {
  [ -f "$_ACT_YML" ] || return 1
  local _name
  _act_output_names | while IFS= read -r _name; do
    _act_output_block "$_ACT_YML" "$_name" | awk '
      BEGIN { q = "\047" }
      /^    description:/ {
        v = $0; sub(/^    description:[ ]*/, "", v); sub(/[ ]+$/, "", v)
        if (v != "" && v != "\"\"" && v != q q) ok = 1
      }
      END { exit !ok }
    ' || echo "$_name"
  done
}

##
# Print the `id:` of every step of the runs section, one per line, in file
# order. Both `    - id: x` and `      id: x` forms are read; quotes are removed.
# @arg $1 yml — path of the YAML file
# @stdout the step IDs
# @return 0 on success, 1 when the file does not exist
_act_step_ids() {
  [ -f "$1" ] || return 1
  _act_section "$1" runs | awk '
    /^(    - |      )id:/ {
      sub(/^ *(- )?id:[ ]*/, ""); gsub(/["\047]/, ""); sub(/[ ]+$/, ""); print
    }
  '
}

##
# Print each step ID referenced as `steps.<id>.` by a `value:` of the top-level
# outputs section that no step of the runs section declares, sorted and unique,
# one per line.
# @arg $1 yml — path of the YAML file (default: _ACT_YML)
# @stdout the dangling step IDs (blank when every reference resolves)
# @return 0 on success, 1 when the file does not exist
_act_dangling_output_refs() {
  local _yml="${1:-$_ACT_YML}" _ids _ref
  _ids=$(_act_step_ids "$_yml") || return 1
  _act_section "$_yml" outputs | awk '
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
# Print every step-level `uses:` value of the runs section that names the
# internal action _ca-checkout-info, one per line, in file order. Comment
# lines are ignored.
# Requires: none (reads _ACT_YML).
# @stdout the matching uses values (blank when no step uses it)
# @return 0 on success, 1 when action.yml does not exist
_act_uses_checkout_info() {
  [ -f "$_ACT_YML" ] || return 1
  _act_section "$_ACT_YML" runs | awk '
    /^ +(- )?["\047]?uses["\047]?:/ && /_ca-checkout-info/ {
      sub(/^ *(- )?["\047]?uses["\047]?:[ ]*/, ""); sub(/[ ]+$/, ""); print
    }
  '
}

##
# Print `exists` when the script file named by the run command of step
# checkout-info (`${GITHUB_ACTION_PATH}/<relative path>`, with
# GITHUB_ACTION_PATH replaced by the directory of action.yml) is a regular
# file, `missing` otherwise.
# Requires: none (reads _ACT_YML).
# @stdout exists | missing
# @return 0 on success, 1 when action.yml does not exist
_act_script_state() {
  [ -f "$_ACT_YML" ] || return 1
  local _rel
  _rel=$(_act_step_run checkout-info | sed -n 's|.*GITHUB_ACTION_PATH}/\([^" ]*\).*|\1|p')
  if [ -n "$_rel" ] && [ -f "$(dirname "$_ACT_YML")/${_rel}" ]; then
    echo exists
  else
    echo missing
  fi
}

##
# Print how many steps of the runs section declare the given step ID.
# Requires: none (reads _ACT_YML).
# @arg $1 id — step ID (e.g. checkout-info)
# @stdout the count
# @return 0 on success, 1 when action.yml does not exist
_act_step_id_count() {
  [ -f "$_ACT_YML" ] || return 1
  _act_step_ids "$_ACT_YML" | grep -cxF "$1" || true
}

# 変異テスト用 (test support)
_ACT_MUT_DIR=''

##
# Create a temp dir for mutated copies of action.yml.
# @return 0 on success
_act_mutant_setup() {
  _ACT_MUT_DIR=$(mktemp -d) || return 1
}

##
# Remove the temp dir of mutated copies.
# @return 0 on success
_act_mutant_teardown() {
  [ -n "$_ACT_MUT_DIR" ] && rm -rf "$_ACT_MUT_DIR"
  _ACT_MUT_DIR=''
}

##
# Write a copy of the real action.yml, changed by a sed script, into the temp
# dir. The real file is never changed.
# Requires: _act_mutant_setup was called.
# @arg $1 script — sed script breaking the copy
# @stdout the path of the mutated copy
# @return 0 on success, 1 when the copy cannot be written
_act_mutant_copy() {
  sed -e "$1" "$_ACT_YML" > "${_ACT_MUT_DIR}/mutant.yml" || return 1
  echo "${_ACT_MUT_DIR}/mutant.yml"
}

##
# Write a copy of the real action.yml into the temp dir with one step block
# (from its `    - name: <name>` line up to the next step) moved right after
# another step block. The real file is never changed.
# Requires: _act_mutant_setup was called.
# @arg $1 name — name of the step to move (e.g. checkout-info)
# @arg $2 after — name of the step to put it behind (e.g. setup-node)
# @stdout the path of the mutated copy
# @return 0 on success, 1 when the copy cannot be written
_act_mutant_move_step() {
  awk -v name="$1" -v after="$2" '
    function flush() { if (pending && moved != "") { printf "%s", moved; moved = "" } pending = 0 }
    /^    - / || /^[^ #]/ {
      if (pending) flush()
      cur = ""
      if ($0 == "    - name: " name) cur = "move"
      else if ($0 == "    - name: " after) pending = 1
    }
    cur == "move" { moved = moved $0 "\n"; next }
    { print }
    END { flush() }
  ' "$_ACT_YML" > "${_ACT_MUT_DIR}/mutant.yml" || return 1
  echo "${_ACT_MUT_DIR}/mutant.yml"
}

# --- テスト本体 ---
##
# action.yml of the public composite action ca-setup-repo.
# Static checks on the checkout-info step that calls the internal
# _ca-checkout-info script and on the outputs read from that step.
Describe 'T-SR-ACTSR: ca-setup-repo/action.yml'
  ##
  # The real action.yml, read as text.
  Describe 'Given: ca-setup-repo/action.yml is read as static text'
    Describe 'When: the checkout-info step of runs.steps is inspected'
      Describe 'Then: [T-01-01] - checkout-info runs checkout-info.sh right after checkout-repo'
        It '[Normal] T-SR-ACTSR-01: step の順序は checkout-repo の直後に checkout-info を挟んだ既存の順序である'
          When call _act_step_names
          The output should equal "$_ACT_STEP_ORDER"
        End

        It '[Normal] T-SR-ACTSR-02: run は GITHUB_ACTION_PATH 経由で _ca-checkout-info の checkout-info.sh を実行する'
          When call _act_step_run checkout-info
          # shellcheck disable=SC2016
          The output should equal 'bash "${GITHUB_ACTION_PATH}/../_ca-checkout-info/scripts/checkout-info.sh"'
        End

        It '[Normal] T-SR-ACTSR-03: step の shell は bash である'
          When call _act_step_shell checkout-info
          The output should equal 'bash'
        End

        It '[Normal] T-SR-ACTSR-04: INPUT_REPO は inputs.repo を読む'
          When call _act_step_env_line checkout-info INPUT_REPO
          # shellcheck disable=SC2016
          The output should equal 'INPUT_REPO: ${{ inputs.repo }}'
        End

        It '[Normal] T-SR-ACTSR-05: INPUT_PATH は inputs.path を読む'
          When call _act_step_env_line checkout-info INPUT_PATH
          # shellcheck disable=SC2016
          The output should equal 'INPUT_PATH: ${{ inputs.path }}'
        End
      End
    End

    Describe 'When: the top-level outputs section is inspected'
      Describe 'Then: [T-01-02] - outputs expose repo-name, dir-name and sha from the checkout-info step'
        It '[Normal] T-SR-ACTSR-06: outputs は dir-name, repo-name, sha の 3 つである'
          When call _act_output_names
          The output should equal "$_ACT_OUTPUT_NAMES"
        End

        It '[Normal] T-SR-ACTSR-07: repo-name は checkout-info の step 出力 repo_name を読む'
          When call _act_output_line repo-name
          # shellcheck disable=SC2016
          The output should equal 'repo-name: ${{ steps.checkout-info.outputs.repo_name }}'
        End

        It '[Normal] T-SR-ACTSR-08: dir-name は checkout-info の step 出力 dir_name を読む'
          When call _act_output_line dir-name
          # shellcheck disable=SC2016
          The output should equal 'dir-name: ${{ steps.checkout-info.outputs.dir_name }}'
        End

        It '[Normal] T-SR-ACTSR-09: sha は checkout-info の step 出力 sha を読む'
          When call _act_output_line sha
          # shellcheck disable=SC2016
          The output should equal 'sha: ${{ steps.checkout-info.outputs.sha }}'
        End

        It '[Normal] T-SR-ACTSR-10: すべての output が空でない description を持つ'
          When call _act_outputs_without_description
          The status should be success
          The output should be blank
        End
      End
    End

    Describe 'When: the wiring of the internal action is inspected'
      Describe 'Then: [T-01-03] - wrong wiring of the internal action is not present'
        It '[Error] T-SR-ACTSR-11: outputs の値は runs.steps で宣言された step ID だけを参照する'
          When call _act_dangling_output_refs
          The status should be success
          The output should be blank
        End

        It '[Error] T-SR-ACTSR-12: どの step も uses: で _ca-checkout-info を呼ばない'
          When call _act_uses_checkout_info
          The status should be success
          The output should be blank
        End
      End
    End

    Describe 'When: the script path and the step id are resolved'
      Describe 'Then: [T-01-04] - the relative script path and the step id resolve to one real target'
        It '[Edge] T-SR-ACTSR-13: run が指す ../_ca-checkout-info/scripts/checkout-info.sh が実在する'
          When call _act_script_state
          The output should equal 'exists'
        End

        It '[Edge] T-SR-ACTSR-14: id checkout-info を宣言する step はちょうど 1 つである'
          When call _act_step_id_count checkout-info
          The output should equal '1'
        End
      End
    End
  End

  ##
  # A temp copy of action.yml with one thing broken; the static checks above
  # must turn RED on it.
  Describe 'Given: a mutated temporary copy of action.yml'
    BeforeEach '_act_mutant_setup'
    AfterEach '_act_mutant_teardown'

    Describe 'When: the static checks run against the copy'
      Describe 'Then: [T-01-05] - the checks detect the broken wiring'
        It '[Error] T-SR-ACTSR-15: repo-name が steps.wrong-id を読むコピーは未宣言 step として検出される'
          _mut=$(_act_mutant_copy 's/steps\.checkout-info\.outputs\.repo_name/steps.wrong-id.outputs.repo_name/')
          When call _act_dangling_output_refs "$_mut"
          The output should equal 'wrong-id'
        End

        It '[Error] T-SR-ACTSR-16: run が other.sh を呼ぶコピーは checkout-info.sh の呼び出しと一致しない'
          _mut=$(_act_mutant_copy 's|_ca-checkout-info/scripts/checkout-info\.sh|_ca-checkout-info/scripts/other.sh|')
          When call _act_step_run checkout-info "$_mut"
          # shellcheck disable=SC2016
          The output should not equal 'bash "${GITHUB_ACTION_PATH}/../_ca-checkout-info/scripts/checkout-info.sh"'
        End

        It '[Error] T-SR-ACTSR-17: checkout-info を setup-node の後ろへ移したコピーは step 順序の検査と一致しない'
          _mut=$(_act_mutant_move_step checkout-info setup-node)
          When call _act_step_names "$_mut"
          The output should not equal "$_ACT_STEP_ORDER"
        End
      End
    End
  End
End
