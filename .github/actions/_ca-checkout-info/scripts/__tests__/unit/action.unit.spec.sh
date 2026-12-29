#!/usr/bin/env bash
# src: .github/actions/_ca-checkout-info/scripts/__tests__/unit/action.unit.spec.sh
# @(#) : static checks for _ca-checkout-info/action.yml
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash

# Test suite for action.yml
# Module: composite-action/checkout-info (test_scope CI)
# Target: _ca-checkout-info/action.yml (static checks)

# --- テスト基盤 ---
# (ShellSpec DSL: Describe / Context / It / When / The)

# --- テスト対象 ---
# The YAML is read, not executed: no Include
_ACT_YML="${SHELLSPEC_PROJECT_ROOT}/.github/actions/_ca-checkout-info/action.yml"

# --- ヘルパー ---
# (none)

# --- 内部ヘルパー ---
# 定数
# The expected outputs names, sorted, one per line; used by T-CI-ACTCI-03
_ACT_OUTPUT_NAMES="dir-name
repo-name
sha"

# The expected inputs names, sorted, one per line; used by T-CI-ACTCI-14
_ACT_INPUT_NAMES="path
repo"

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
# Print the body of one direct child (2-space indent) of a top-level section
# of action.yml: the lines after `  <name>:` up to, not including, the next
# direct child or the end of the section.
# Requires: none (reads _ACT_YML).
# @arg $1 key — top-level key name (e.g. inputs, outputs)
# @arg $2 name — child key name (e.g. repo)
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
# @arg $1 name — input name (e.g. repo)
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
# Print the names under the top-level `inputs` section, sorted, one per line.
# Requires: none (reads _ACT_YML).
# @stdout the sorted input names
# @return 0 on success, 1 when action.yml does not exist
_act_input_names() {
  [ -f "$_ACT_YML" ] || return 1
  _act_child_names inputs | LC_ALL=C sort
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
# Print one output of the top-level outputs section as `<name>: <value>`, the
# value read verbatim from the `    value:` line of that output's own block.
# Requires: none (reads _ACT_YML).
# @arg $1 name — output name (e.g. repo-name)
# @stdout the mapping line (blank when the output has no value line)
# @return 0 on success, 1 when action.yml does not exist
_act_output_line() {
  [ -f "$_ACT_YML" ] || return 1
  _act_child_block outputs "$1" | awk -v name="$1" '
    /^    value:/ { v = $0; sub(/^    value:[ ]*/, "", v); sub(/[ ]+$/, "", v); print name ": " v }
  '
}

##
# Print each output of the top-level outputs section whose own block has no
# non-empty `    description:` line, sorted, one per line.
# Requires: none (reads _ACT_YML).
# @stdout the output names lacking a description (blank when all have one)
# @return 0 on success, 1 when action.yml does not exist
_act_outputs_without_description() {
  [ -f "$_ACT_YML" ] || return 1
  local _name
  _act_output_names | while IFS= read -r _name; do
    _act_child_block outputs "$_name" \
      | grep -Eq '^    description:[ ]*[^ ]' || echo "$_name"
  done
}

##
# Print each input of the top-level inputs section whose own block has no
# non-empty `    description:` line, sorted, one per line.
# Requires: none (reads _ACT_YML).
# @stdout the input names lacking a description (blank when all have one)
# @return 0 on success, 1 when action.yml does not exist
_act_inputs_without_description() {
  [ -f "$_ACT_YML" ] || return 1
  local _name
  _act_input_names | while IFS= read -r _name; do
    _act_child_block inputs "$_name" | awk '
      BEGIN { q = "\047" }
      /^    description:/ {
        v = $0; sub(/^    description:[ ]*/, "", v); sub(/[ ]+$/, "", v)
        if (v ~ /^[|>][-+]?$/) { blk = 1; next }
        if (v != "" && v != "\"\"" && v != q q) ok = 1
        next
      }
      blk && /^      +[^ ]/ { ok = 1 }
      END { exit !ok }
    ' || echo "$_name"
  done
}

##
# Print `internal` when the top-level `name` starts with `_ca-` (quotes
# ignored), `not internal` otherwise.
# Requires: none (reads _ACT_YML).
# @stdout internal | not internal
# @return 0 on success, 1 when action.yml does not exist
_act_name_prefix_state() {
  [ -f "$_ACT_YML" ] || return 1
  case "$(_act_top_text name | tr -d "\"'")" in
    _ca-*) echo internal ;;
    *) echo 'not internal' ;;
  esac
}

##
# Print the value of every step-level `uses:` of the runs section, one per
# line, in file order. Comment lines are ignored.
# Requires: none (reads _ACT_YML).
# @stdout the uses values (blank when no step uses an action)
# @return 0 on success, 1 when action.yml does not exist
_act_steps_with_uses() {
  [ -f "$_ACT_YML" ] || return 1
  _act_section runs | awk '
    /^ +(- )?["\047]?uses["\047]?:/ {
      sub(/^ *(- )?["\047]?uses["\047]?:[ ]*/, ""); sub(/[ ]+$/, ""); print
    }
  '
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
# Print the `shell:` value of the n-th step of the runs section, quotes
# removed.
# Requires: none (reads _ACT_YML).
# @arg $1 n — step index, starting at 1
# @stdout the shell name (blank when the step has no shell)
# @return 0 on success, 1 when action.yml does not exist
_act_step_shell() {
  [ -f "$_ACT_YML" ] || return 1
  _act_step "$1" | awk '
    /^(    - |      )shell:/ {
      sub(/^ *(- )?shell:[ ]*/, ""); gsub(/["'\'']/, ""); sub(/[ ]+$/, ""); print
    }
  '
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
# Print one env var of the n-th step of the runs section as `KEY: value`,
# the value kept verbatim (only direct children of `env:`, 8-space indent).
# Requires: none (reads _ACT_YML).
# @arg $1 n — step index, starting at 1
# @arg $2 key — env var name (e.g. INPUT_REPO)
# @stdout the `KEY: value` line (blank when the step does not map the var)
# @return 0 on success, 1 when action.yml does not exist
_act_step_env_line() {
  [ -f "$_ACT_YML" ] || return 1
  _act_step "$1" | awk -v key="$2" '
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
# Print the value of `runs.using` (2-space indent under the runs section).
# Requires: none (reads _ACT_YML).
# @stdout the value, verbatim
# @return 0 on success, 1 when action.yml does not exist
_act_runs_using() {
  [ -f "$_ACT_YML" ] || return 1
  _act_section runs | sed -n 's/^  using:[ ]*\(.*[^ ]\)[ ]*$/\1/p'
}

##
# Print the number of steps of the runs section (lines of the form `    - `).
# Requires: none (reads _ACT_YML).
# @stdout the step count
# @return 0 on success, 1 when action.yml does not exist
_act_step_count() {
  [ -f "$_ACT_YML" ] || return 1
  _act_section runs | grep -c '^    - ' || true
}

##
# Print `exists` when the script file named by the run command of step 1
# (`${GITHUB_ACTION_PATH}/<relative path>`) is present next to action.yml,
# `missing` otherwise.
# Requires: none (reads _ACT_YML).
# @stdout exists | missing
# @return 0 on success, 1 when action.yml does not exist
_act_script_state() {
  [ -f "$_ACT_YML" ] || return 1
  local _rel
  _rel=$(_act_step_run 1 | sed -n 's|.*GITHUB_ACTION_PATH}/\([^" ]*\).*|\1|p')
  if [ -n "$_rel" ] && [ -f "$(dirname "$_ACT_YML")/${_rel}" ]; then
    echo exists
  else
    echo missing
  fi
}

##
# Print the text of one top-level scalar key: the inline value, or for a block
# scalar (`|` / `>`) its non-blank body lines.
# Requires: none (reads _ACT_YML).
# @arg $1 key — top-level key name (name, description)
# @stdout the text (blank when the key is absent or empty)
# @return 0 on success, 1 when action.yml does not exist
_act_top_text() {
  [ -f "$_ACT_YML" ] || return 1
  awk -v key="$1" '
    /^[^ #]/ { in_blk = 0 }
    $0 ~ ("^" key ":") {
      v = $0; sub("^" key ":[ ]*", "", v); sub(/[ ]+$/, "", v)
      if (v != "" && v != "|" && v != ">") print v
      in_blk = 1; next
    }
    in_blk && /[^ ]/ { print }
  ' "$_ACT_YML"
}

##
# Print every non-comment line of action.yml that grants `contents: write`,
# `id-token: write` or `permissions: write-all` (forbidden for .github/actions
# by CLAUDE.md), whitespace trimmed, in file order. Quoted values, a trailing
# comment and flow style (`permissions: { contents: write }`) are detected too.
# Requires: none (reads _ACT_YML).
# @stdout the forbidden permission lines (blank when there are none)
# @return 0 on success, 1 when action.yml does not exist
_act_forbidden_permissions() {
  [ -f "$_ACT_YML" ] || return 1
  awk '
    BEGIN {
      q = "[\"\047]?"
      write_re = "(^|[{,[:space:]])" q "(contents|id-token)" q "[[:space:]]*:[[:space:]]*" q "write" q "([[:space:],}#]|$)"
      all_re = "^permissions:[[:space:]]*" q "write-all" q "([[:space:]#]|$)"
    }
    /^[[:space:]]*#/ { next }
    $0 ~ write_re || $0 ~ all_re { sub(/^[[:space:]]+/, ""); sub(/[[:space:]]+$/, ""); print }
  ' "$_ACT_YML"
}

# 変異テスト用 (test support)
_ACT_YML_ORIG="$_ACT_YML"
_ACT_MUT_DIR=''

##
# Create a temp dir holding a copy of the original action.yml.
# @return 0 on success
_act_mutant_setup() {
  _ACT_MUT_DIR=$(mktemp -d) || return 1
  cp "$_ACT_YML_ORIG" "${_ACT_MUT_DIR}/action.yml"
}

##
# Remove the temp dir and restore _ACT_YML to the original action.yml.
# @return 0 on success
_act_mutant_teardown() {
  [ -n "$_ACT_MUT_DIR" ] && rm -rf "$_ACT_MUT_DIR"
  _ACT_MUT_DIR=''
  _ACT_YML="$_ACT_YML_ORIG"
}

##
# Apply a sed script to the temp copy, point _ACT_YML at it and run a command.
# @arg $1 script — sed script breaking the copy (blank: no change)
# @arg $@ command and its arguments, run against the copy
# @return the exit status of the command
_act_mutant_call() {
  local _script="$1"
  shift
  sed -e "$_script" "${_ACT_MUT_DIR}/action.yml" > "${_ACT_MUT_DIR}/mutant.yml" || return 1
  _ACT_YML="${_ACT_MUT_DIR}/mutant.yml"
  "$@"
}

# --- テスト本体 ---
##
# action.yml of the internal composite action _ca-checkout-info.
# Static checks on the YAML sections, extracted section by section.
# Test IDs: T-CI-ACTCI-01 .. T-CI-ACTCI-45
Describe 'T-CI-ACTCI: action.yml'
  ##
  # Inputs contract.
  # Verifies each input is required, read only from that input's own block.
  # Test IDs: T-CI-ACTCI-01
  Describe '入力の契約'
    Context 'When: 正常系'
      It '[Normal] T-CI-ACTCI-01: repo は必須で既定値を持たない'
        When call _act_input_contract repo
        The output should equal 'repo required=true default='
      End

      It '[Normal] T-CI-ACTCI-02: path は必須で既定値を持たない'
        When call _act_input_contract path
        The output should equal 'path required=true default='
      End
    End
  End

  ##
  # Mapping of outputs to step outputs.
  # Verifies the outputs section declares exactly the three kebab-case outputs
  # and each reads its matching step output.
  # Test IDs: T-CI-ACTCI-03
  Describe '出力の対応付け'
    Context 'When: 正常系'
      It '[Normal] T-CI-ACTCI-03: outputs は kebab-case の 3 つである'
        When call _act_output_names
        The output should equal "$_ACT_OUTPUT_NAMES"
      End

      It '[Normal] T-CI-ACTCI-04: repo-name は step 出力 repo_name を読む'
        When call _act_output_line repo-name
        The output should equal 'repo-name: ${{ steps.checkout-info.outputs.repo_name }}'
      End

      It '[Normal] T-CI-ACTCI-05: dir-name は step 出力 dir_name を読む'
        When call _act_output_line dir-name
        The output should equal 'dir-name: ${{ steps.checkout-info.outputs.dir_name }}'
      End

      It '[Normal] T-CI-ACTCI-06: sha は step 出力 sha を読む'
        When call _act_output_line sha
        The output should equal 'sha: ${{ steps.checkout-info.outputs.sha }}'
      End

      It '[Normal] T-CI-ACTCI-07: すべての output が空でない description を持つ'
        When call _act_outputs_without_description
        The status should be success
        The output should be blank
      End
    End
  End

  ##
  # The single bash step of the runs section.
  # Verifies its step ID and shell.
  # Test IDs: T-CI-ACTCI-08
  Describe 'step の id と shell'
    Context 'When: 正常系'
      It '[Normal] T-CI-ACTCI-08: step の id は checkout-info である'
        When call _act_step_ids
        The output should equal 'checkout-info'
      End

      It '[Normal] T-CI-ACTCI-09: step の shell は bash である'
        When call _act_step_shell 1
        The output should equal 'bash'
      End
    End
  End

  ##
  # Entry script and env pass-through of the bash step.
  # Verifies the run command executes the entry script via GITHUB_ACTION_PATH
  # and the inputs reach the script only through env.
  # Test IDs: T-CI-ACTCI-10
  Describe 'スクリプトの実行と環境変数'
    Context 'When: 正常系'
      It '[Normal] T-CI-ACTCI-10: run は GITHUB_ACTION_PATH 経由で checkout-info.sh を実行する'
        When call _act_step_run 1
        The output should equal 'bash "${GITHUB_ACTION_PATH}/scripts/checkout-info.sh"'
      End

      It '[Normal] T-CI-ACTCI-11: INPUT_REPO は inputs.repo を読む'
        When call _act_step_env_line 1 INPUT_REPO
        The output should equal 'INPUT_REPO: ${{ inputs.repo }}'
      End

      It '[Normal] T-CI-ACTCI-12: INPUT_PATH は inputs.path を読む'
        When call _act_step_env_line 1 INPUT_PATH
        The output should equal 'INPUT_PATH: ${{ inputs.path }}'
      End
    End
  End

  ##
  # Dangling output references.
  # Verifies no output value references a step ID that no step declares.
  # Test IDs: T-CI-ACTCI-13
  Describe '未宣言 step への参照'
    Context 'When: 異常系'
      It '[Error] T-CI-ACTCI-13: outputs の値は実在する step ID だけを参照する'
        When call _act_dangling_output_refs
        The status should be success
        The output should be blank
      End
    End
  End

  ##
  # Exact input set.
  # Verifies the inputs section declares exactly repo and path.
  # Test IDs: T-CI-ACTCI-14
  Describe '入力の集合'
    Context 'When: エッジケース'
      It '[Edge] T-CI-ACTCI-14: inputs は repo と path のみである'
        When call _act_input_names
        The output should equal "$_ACT_INPUT_NAMES"
      End
    End
  End

  ##
  # Structure of the action.
  # Verifies it is a composite action with exactly one step whose script exists,
  # and that its top-level name and description are not empty.
  # Test IDs: T-CI-ACTCI-15 .. T-CI-ACTCI-18
  Describe 'action の構造'
    Context 'When: 正常系'
      It '[Normal] T-CI-ACTCI-15: runs.using は composite である'
        When call _act_runs_using
        The output should equal 'composite'
      End

      It '[Normal] T-CI-ACTCI-16: step は 1 つだけである'
        When call _act_step_count
        The output should equal '1'
      End

      It '[Normal] T-CI-ACTCI-17: run が指す scripts/checkout-info.sh が存在する'
        When call _act_script_state
        The output should equal 'exists'
      End
    End

    Context 'When: エッジケース'
      It '[Edge] T-CI-ACTCI-18: name と description が空でない'
        _act_name_and_description() {
          [ -n "$(_act_top_text name)" ] && [ -n "$(_act_top_text description)" ] && echo present
        }
        When call _act_name_and_description
        The output should equal 'present'
      End
    End
  End

  ##
  # Static conventions of an internal action.
  # Verifies every input has a description, the name starts with _ca-, and no
  # step uses `uses:` (script-only composite).
  # Test IDs: T-CI-ACTCI-34 .. T-CI-ACTCI-36
  Describe '内部 action の規約'
    Context 'When: 正常系'
      It '[Normal] T-CI-ACTCI-34: すべての input が空でない description を持つ'
        When call _act_inputs_without_description
        The status should be success
        The output should be blank
      End

      It '[Normal] T-CI-ACTCI-35: name は _ca- で始まる'
        When call _act_name_prefix_state
        The output should equal 'internal'
      End

      It '[Normal] T-CI-ACTCI-36: どの step も uses: を持たない'
        When call _act_steps_with_uses
        The status should be success
        The output should be blank
      End
    End
  End

  ##
  # Mutation guards.
  # Verifies the static checks above detect a broken copy of action.yml: each
  # case breaks one thing in a temp copy and points _ACT_YML at the copy.
  # Test IDs: T-CI-ACTCI-19 .. T-CI-ACTCI-33, T-CI-ACTCI-37 .. T-CI-ACTCI-45
  Describe '変異の検出'
    BeforeEach '_act_mutant_setup'
    AfterEach '_act_mutant_teardown'

    Context 'When: 正常系'
      It '[Normal] T-CI-ACTCI-19: 変更しないコピーは禁止 permissions を含まない'
        When call _act_mutant_call '' _act_forbidden_permissions
        The status should be success
        The output should be blank
      End
    End

    Context 'When: 異常系'
      It '[Error] T-CI-ACTCI-20: repo-name を消すと outputs は dir-name と sha だけになる'
        When call _act_mutant_call '/^  repo-name:/,/^    value:/d' _act_output_names
        The output should equal 'dir-name
sha'
      End

      It '[Error] T-CI-ACTCI-21: dir-name を消すと outputs は repo-name と sha だけになる'
        When call _act_mutant_call '/^  dir-name:/,/^    value:/d' _act_output_names
        The output should equal 'repo-name
sha'
      End

      It '[Error] T-CI-ACTCI-22: sha を消すと outputs は dir-name と repo-name だけになる'
        When call _act_mutant_call '/^  sha:/,/^    value:/d' _act_output_names
        The output should equal 'dir-name
repo-name'
      End

      It '[Error] T-CI-ACTCI-23: repo-name の値が steps.wrong-id を読むと未宣言 step として検出される'
        When call _act_mutant_call 's/steps\.checkout-info\.outputs\.repo_name/steps.wrong-id.outputs.repo_name/' _act_dangling_output_refs
        The output should equal 'wrong-id'
      End

      It '[Error] T-CI-ACTCI-24: shell: bash を消すと step の shell は空になる'
        When call _act_mutant_call '/^      shell: bash$/d' _act_step_shell 1
        The output should be blank
      End

      It '[Error] T-CI-ACTCI-25: run が other.sh を呼ぶと checkout-info.sh の呼び出しと一致しない'
        When call _act_mutant_call 's|scripts/checkout-info\.sh|scripts/other.sh|' _act_step_run 1
        The output should equal 'bash "${GITHUB_ACTION_PATH}/scripts/other.sh"'
      End

      It '[Error] T-CI-ACTCI-26: contents: write を足すと禁止 permissions として検出される'
        When call _act_mutant_call 's/^runs:/permissions:\
  contents: write\
runs:/' _act_forbidden_permissions
        The output should equal 'contents: write'
      End

      It '[Error] T-CI-ACTCI-27: id-token: write を足すと禁止 permissions として検出される'
        When call _act_mutant_call 's/^runs:/permissions:\
  id-token: write\
runs:/' _act_forbidden_permissions
        The output should equal 'id-token: write'
      End

      It '[Error] T-CI-ACTCI-29: 引用符付きの contents: "write" も検出される'
        When call _act_mutant_call 's/^runs:/permissions:\
  contents: "write"\
runs:/' _act_forbidden_permissions
        The output should equal 'contents: "write"'
      End

      It '[Error] T-CI-ACTCI-30: 行末コメント付きの contents: write # x も検出される'
        When call _act_mutant_call 's/^runs:/permissions:\
  contents: write # x\
runs:/' _act_forbidden_permissions
        The output should equal 'contents: write # x'
      End

      It '[Error] T-CI-ACTCI-31: flow style の permissions: { id-token: write } も検出される'
        When call _act_mutant_call 's/^runs:/permissions: { id-token: write }\
runs:/' _act_forbidden_permissions
        The output should equal 'permissions: { id-token: write }'
      End

      It '[Error] T-CI-ACTCI-32: permissions: write-all も検出される'
        When call _act_mutant_call 's/^runs:/permissions: write-all\
runs:/' _act_forbidden_permissions
        The output should equal 'permissions: write-all'
      End

      It '[Error] T-CI-ACTCI-37: repo の description 行を消すと description 欠落として検出される'
        When call _act_mutant_call '/^  repo:/,/^    required:/{/^    description:/d;}' _act_inputs_without_description
        The output should equal 'repo'
      End

      It '[Error] T-CI-ACTCI-38: name の _ca- 接頭辞を消すと internal として検出されない'
        When call _act_mutant_call 's/^name: "_ca-/name: "ca-/' _act_name_prefix_state
        The output should equal 'not internal'
      End

      It '[Error] T-CI-ACTCI-39: uses: の step を足すと uses: として検出される'
        When call _act_mutant_call '$a\
    - uses: actions/checkout@v4' _act_steps_with_uses
        The output should equal 'actions/checkout@v4'
      End

      # 回帰ガード: 既存ヘルパー (T-CI-ACTCI-07) は実装済みのため、このテストは追加時点で green
      It '[Error] T-CI-ACTCI-42: sha の description 行を消すと description 欠落として検出される'
        When call _act_mutant_call '/^  sha:/,/^    value:/{/^    description:/d;}' _act_outputs_without_description
        The output should equal 'sha'
      End

      It '[Error] T-CI-ACTCI-43: description が本文なしのブロックスカラーだと description 欠落として検出される'
        When call _act_mutant_call 's/^    description: "Checkout path.*$/    description: |/' _act_inputs_without_description
        The output should equal 'path'
      End

      It '[Error] T-CI-ACTCI-44: step の 2 つ目以降のキーとしての uses: も検出される'
        When call _act_mutant_call '$a\
      uses: actions/checkout@v4' _act_steps_with_uses
        The output should equal 'actions/checkout@v4'
      End
    End

    Context 'When: エッジケース'
      It '[Edge] T-CI-ACTCI-28: repo-name を repo_name に改名すると期待する出力名と一致しない'
        When call _act_mutant_call 's/^  repo-name:/  repo_name:/' _act_output_names
        The output should equal 'dir-name
repo_name
sha'
      End

      It '[Edge] T-CI-ACTCI-33: contents: read は禁止 permissions として検出されない'
        When call _act_mutant_call 's/^runs:/permissions:\
  contents: read\
runs:/' _act_forbidden_permissions
        The status should be success
        The output should be blank
      End

      It '[Edge] T-CI-ACTCI-40: path の description が空文字列だと description 欠落として検出される'
        When call _act_mutant_call 's/^    description: "Checkout path.*$/    description: ""/' _act_inputs_without_description
        The output should equal 'path'
      End

      It '[Edge] T-CI-ACTCI-41: コメントアウトされた uses: 行は検出されない'
        When call _act_mutant_call '$a\
    # uses: actions/checkout@v4\
      # uses: actions/checkout@v4' _act_steps_with_uses
        The status should be success
        The output should be blank
      End

      It '[Edge] T-CI-ACTCI-45: 本文を持つブロックスカラーの description は欠落とみなされない'
        When call _act_mutant_call 's/^    description: "Checkout path.*$/    description: |\
      Checkout path./' _act_inputs_without_description
        The status should be success
        The output should be blank
      End
    End
  End
End
