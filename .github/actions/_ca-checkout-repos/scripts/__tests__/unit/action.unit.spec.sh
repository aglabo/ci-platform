#!/usr/bin/env bash
# src: .github/actions/_ca-checkout-repos/scripts/__tests__/unit/action.unit.spec.sh
# @(#) : checks for _ca-checkout-repos/action.yml (metadata, inputs, outputs, runs steps, report run body)
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash
# shellcheck disable=SC2016

# Test suite for action.yml
# Module: _ca-checkout-repos (test_scope CCR)
# Target: _ca-checkout-repos/action.yml (static checks)

# --- テスト基盤 ---
# (ShellSpec DSL: Describe / Context / It / When / The)

# --- テスト対象 ---
# The YAML is read, not executed: no Include
_ACT_YML="${SHELLSPEC_PROJECT_ROOT}/.github/actions/_ca-checkout-repos/action.yml"

# --- ヘルパー ---
# Static step readers (yaml-step walker _YS_WALK_AWK)
Include "${SHELLSPEC_PROJECT_ROOT}/.github/actions/ca-setup-repo/scripts/__tests__/helpers/yaml-step.sh"

# --- 内部ヘルパー ---
# 定数
# The expected input names, sorted, one per line; used by the input set case
_ACT_INPUT_NAMES="path
repo
version
version-required"
# The expected runs step names in file order; used by the step order case
_ACT_STEP_NAMES='validate-inputs checkout checkout-error report'
# The expected value of the checked-out output
_ACT_CHECKED_OUT_VALUE='${{ steps.report.outputs.checked-out }}'
# The only command of the validate-inputs step; inputs arrive only through env
_ACT_VALIDATE_RUN='bash "${GITHUB_ACTION_PATH}/scripts/validate-inputs.sh"'
# The if: of the checkout-error step: only a failed checkout of a given version
_ACT_CHECKOUT_ERROR_IF="failure() && steps.checkout.outcome == 'failure' && inputs.version != ''"
# The with.ref of the checkout step: the version as a full tag ref (a bare name
# would let a branch of the same name win); else the default branch, only for
# the workflow's own repository (actions/checkout would take the triggering ref
# there); else empty
_ACT_CHECKOUT_REF="\${{ (inputs.version && format('refs/tags/{0}', inputs.version)) || (inputs.repo == github.repository && github.event.repository.default_branch) || '' }}"
# The pinned uses: ref of the checkout step (actions/checkout v7.0.1, full SHA)
_ACT_CHECKOUT_USES='actions/checkout@3d3c42e5aac5ba805825da76410c181273ba90b1'

# 関数
##
# Print the text of one top-level scalar key: the inline value, or for a block
# scalar (`|` / `>`) its non-blank body lines.
# @arg $1 key — top-level key name (name, description)
# @stdout the text, verbatim (blank when the key is absent or empty)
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
# Print the text of one top-level scalar key with surrounding quotes removed
# (see _act_top_text).
# @arg $1 key — top-level key name (name, description)
# @stdout the text (blank when the key is absent or empty)
# @return 0 on success, 1 when action.yml does not exist
_act_top_value() {
  _act_top_text "$1" | sed -e "s/^[\"']//" -e "s/[\"']\$//"
  return "${PIPESTATUS[0]}"
}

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
# Print the body of one direct child (2-space indent) of a top-level section:
# the lines after `  <name>:` up to, not including, the next direct child or
# the end of the section.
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
# Print the value of one key (4-space indent) of a child block verbatim: only
# the leading `key:` and trailing spaces are removed, quotes are kept.
# @arg $1 section — top-level key name (inputs, outputs)
# @arg $2 name — child key name (e.g. version)
# @arg $3 key — key of the child block (e.g. default, value)
# @stdout the raw value (blank when the key is absent)
# @return 0 on success, 1 when action.yml does not exist
_act_child_raw_field() {
  [ -f "$_ACT_YML" ] || return 1
  _act_child_block "$1" "$2" | awk -v key="$3" '
    $0 ~ ("^    " key ":") { v = $0; sub(/^    [^:]*:[ ]*/, "", v); sub(/[ ]+$/, "", v); print v }
  '
}

##
# Print the value of one key of a child block with surrounding quotes removed
# (see _act_child_raw_field).
# @arg $1 section — top-level key name (inputs, outputs)
# @arg $2 name — child key name
# @arg $3 key — key of the child block
# @stdout the value (blank when the key is absent or its value is "")
# @return 0 on success, 1 when action.yml does not exist
_act_child_field() {
  [ -f "$_ACT_YML" ] || return 1
  _act_child_raw_field "$1" "$2" "$3" | sed -e "s/^[\"']//" -e "s/[\"']\$//"
}

##
# Print the names under the top-level `inputs` section, sorted, one per line.
# @arg $1 yml — path of the YAML file (default: _ACT_YML)
# @stdout the sorted input names
# @return 0 on success, 1 when the file does not exist
_act_input_names() {
  _act_child_names inputs "${1:-$_ACT_YML}"
}

##
# Print the body of one input block (see _act_child_block).
# @arg $1 name — input name (e.g. repo)
# @stdout the input block body lines (blank when the input is absent)
# @return 0 on success, 1 when action.yml does not exist
_act_input_block() {
  _act_child_block inputs "$1"
}

##
# Print the raw value (quotes kept) of one key of an input block.
# @arg $1 name — input name
# @arg $2 key — key of the input block (e.g. default)
# @stdout the raw value (blank when the key is absent)
# @return 0 on success, 1 when action.yml does not exist
_act_input_raw_field() {
  _act_child_raw_field inputs "$1" "$2"
}

##
# Print the value (quotes removed) of one key of an input block.
# @arg $1 name — input name
# @arg $2 key — key of the input block (e.g. required, description)
# @stdout the value (blank when the key is absent or its value is "")
# @return 0 on success, 1 when action.yml does not exist
_act_input_field() {
  _act_child_field inputs "$1" "$2"
}

##
# Print each expected input (_ACT_INPUT_NAMES) whose key does not equal the
# given value (quotes removed), one per line. Inputs missing from action.yml
# are listed too.
# @arg $1 key — key of the input block (e.g. required)
# @arg $2 want — expected value (e.g. false)
# @stdout the input names that differ (blank when all match)
# @return 0 on success, 1 when action.yml does not exist
_act_inputs_not_equal() {
  [ -f "$_ACT_YML" ] || return 1
  local _name
  while IFS= read -r _name; do
    [ "$(_act_input_field "$_name" "$1")" = "$2" ] || echo "$_name"
  done <<< "$_ACT_INPUT_NAMES"
}

##
# Print each expected input (_ACT_INPUT_NAMES) whose description is blank or
# absent, one per line.
# @stdout the input names lacking a description (blank when all have one)
# @return 0 on success, 1 when action.yml does not exist
_act_inputs_without_description() {
  [ -f "$_ACT_YML" ] || return 1
  local _name
  while IFS= read -r _name; do
    [ -n "$(_act_input_field "$_name" description)" ] || echo "$_name"
  done <<< "$_ACT_INPUT_NAMES"
}

##
# Print the names under the top-level `outputs` section, sorted, one per line.
# @stdout the sorted output names
# @return 0 on success, 1 when action.yml does not exist
_act_output_names() {
  _act_child_names outputs
}

##
# Print whether the top-level outputs section declares the given output as a
# whole name (a longer name such as checked-out-x does not count).
# @arg $1 name — output name (e.g. checked-out)
# @stdout present | absent
# @return 0 on success, 1 when action.yml does not exist
_act_has_output() {
  local _names
  _names=$(_act_output_names) || return 1
  if printf '%s\n' "$_names" | grep -qxF -- "$1"; then
    echo present
  else
    echo absent
  fi
}

##
# Print the value (quotes removed) of one key of an output block.
# @arg $1 name — output name (e.g. checked-out)
# @arg $2 key — key of the output block (description, value)
# @stdout the value (blank when the key is absent or empty)
# @return 0 on success, 1 when action.yml does not exist
_act_output_field() {
  _act_child_field outputs "$1" "$2"
}

##
# Print the value of `runs.using` (2-space indent under the runs section).
# @stdout the value, verbatim
# @return 0 on success, 1 when action.yml does not exist
_act_runs_using() {
  [ -f "$_ACT_YML" ] || return 1
  _act_section runs | sed -n 's/^  using:[ ]*\(.*[^ ]\)[ ]*$/\1/p'
}

##
# Print the `name:` values of the runs steps in file order, space-joined
# (read with the yaml-step walker).
# @arg $1 yml — path of the YAML file (default: _ACT_YML)
# @stdout the step names (blank when there are no steps)
# @return 0 on success, 1 when the file does not exist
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
# Print the `name:` value of the first runs step (read with the yaml-step
# walker).
# @stdout the first step name (blank when there are no steps)
# @return 0 on success, 1 when action.yml does not exist
_act_first_step() {
  [ -f "$_ACT_YML" ] || return 1
  gawk -e "$_YS_WALK_AWK" -e 'END { if (steps > 0) print name[1] }' "$_ACT_YML"
}

##
# Print the `name:` value of the n-th runs step (read with the yaml-step
# walker).
# @arg $1 n — step number, 1-based
# @arg $2 yml — path of the YAML file (default: _ACT_YML)
# @stdout the step name (blank when there is no such step)
# @return 0 on success, 1 when the file does not exist
_act_step_name_at() {
  local _yml="${2:-$_ACT_YML}"
  [ -f "$_yml" ] || return 1
  gawk -v n="$1" -e "$_YS_WALK_AWK" -e 'END { if (n <= steps) print name[n] }' "$_yml"
}

##
# Print the `name:` values of the runs steps that have a `uses:` key, in file
# order, space-joined (read with the yaml-step walker).
# @arg $1 yml — path of the YAML file (default: _ACT_YML)
# @stdout the step names (blank when no step has uses:)
# @return 0 on success, 1 when the file does not exist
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
# Print the `uses:` ref of a runs step with a trailing ` # ...` comment
# (e.g. `# v7.0.1`) removed.
# @arg $1 name — step name (e.g. checkout)
# @arg $2 yml — path of the YAML file (default: _ACT_YML)
# @stdout the ref (blank when the step has no uses:)
# @return 0 on success, 1 when the file does not exist or not exactly one step
#   has that name
_act_uses_ref() {
  ys_step_value uses "$1" "${2:-$_ACT_YML}" | sed -e 's/[ ]\{1,\}#.*$//'
  return "${PIPESTATUS[0]}"
}

##
# Print the value of a `with:` child of a runs step, kept verbatim with
# trailing spaces removed (the walker path with.<key>; see _ys_lookup).
# @arg $1 key — key under with: (e.g. ref)
# @arg $2 name — step name (e.g. checkout)
# @arg $3 yml — path of the YAML file (default: _ACT_YML)
# @stdout the value (blank when the step has no such with: key)
# @return 0 on success, 1 when the file does not exist or not exactly one step
#   has that name
_act_step_with() {
  _ys_lookup "$2" "${3:-$_ACT_YML}" "with.$1"
}

##
# Print whether the `if:` of a runs step forces it to run: the expression,
# bare or wrapped in `${{ }}`, contains always() or failure().
# @arg $1 name — step name (e.g. checkout)
# @arg $2 yml — path of the YAML file (default: _ACT_YML)
# @stdout forced | not-forced
# @return 0 on success, 1 when the file does not exist or not exactly one step
#   has that name
_act_if_forces_run() {
  local _cond
  _cond=$(ys_step_value if "$1" "${2:-$_ACT_YML}") || return 1
  # A contained match covers the bare form and the ${{ ... }} wrapped form
  case "$_cond" in
    *'always()'* | *'failure()'*) echo forced ;;
    *) echo not-forced ;;
  esac
}

# report step 実行用 (test support)
##
# Create an empty temp file and export it as GITHUB_OUTPUT for the report step.
# @return 0 on success, 1 when the temp file cannot be created
_act_report_setup() {
  GITHUB_OUTPUT=$(mktemp) || return 1
  export GITHUB_OUTPUT
}

##
# Remove the temp GITHUB_OUTPUT file made by _act_report_setup.
_act_report_teardown() {
  [ -n "$GITHUB_OUTPUT" ] && rm -f "$GITHUB_OUTPUT"
  GITHUB_OUTPUT=''
}

##
# Run the run: body of the report step (read from action.yml) with bash -e,
# as a step does, with the inputs passed through the INPUT_* env vars.
# Requires: _act_report_setup was called (GITHUB_OUTPUT).
# @arg $1 repo — value of INPUT_REPO
# @arg $2 version — value of INPUT_VERSION
# @arg $3 path — value of INPUT_PATH
# @stdout the stdout of the run body
# @return the exit status of the run body, 1 when the body cannot be read
_act_run_report() {
  local _body
  _body=$(ys_step_run report "$_ACT_YML") || return 1
  INPUT_REPO="$1" INPUT_VERSION="$2" INPUT_PATH="$3" bash -eo pipefail -c "$_body"
}

##
# Run the report step body (see _act_run_report) with its stdout discarded and
# print what it wrote to GITHUB_OUTPUT.
# @arg $1 repo, $2 version, $3 path — see _act_run_report
# @stdout the contents of GITHUB_OUTPUT
# @return the exit status of the run body
_act_report_output() {
  _act_run_report "$@" > /dev/null || return
  cat "$GITHUB_OUTPUT"
}

##
# Create a temp dir used as another cwd for the report step.
# @return 0 on success, 1 when the temp dir cannot be created
_act_cwd_setup() {
  _ACT_CWD=$(mktemp -d) || return 1
}

##
# Remove the temp dir made by _act_cwd_setup.
_act_cwd_teardown() {
  [ -n "$_ACT_CWD" ] && rm -rf "$_ACT_CWD"
  _ACT_CWD=''
}

##
# Run the report step body (see _act_run_report) from the given cwd, in a
# subshell, with GITHUB_WORKSPACE set to a runner-like workspace path.
# @arg $1 dir — cwd for the run body
# @arg $2 repo, $3 version, $4 path — see _act_run_report
# @stdout the stdout of the run body
# @return the exit status of the run body, 1 when dir cannot be entered
_act_run_report_in() {
  (
    cd "$1" || exit 1
    shift
    GITHUB_WORKSPACE='/home/runner/work/ws/ws' _act_run_report "$@"
  )
}

##
# Run the run: body of the checkout-error step (read from action.yml) with
# bash -e, as a step does, with the inputs passed through the INPUT_* env vars.
# @arg $1 repo — value of INPUT_REPO
# @arg $2 version — value of INPUT_VERSION
# @stdout the stdout of the run body
# @return the exit status of the run body, 0 when the step has no run:, 1 when
#   the step cannot be read
_act_run_checkout_error() {
  local _body
  _body=$(ys_step_run checkout-error "$_ACT_YML") || return 1
  INPUT_REPO="$1" INPUT_VERSION="$2" bash -eo pipefail -c "$_body"
}

# 変異テスト用 (test support)
##
# Write a copy of the real action.yml, changed by a sed script, into the
# yaml-step temp dir (YS_MUT_DIR). The real file is never changed.
# Requires: ys_mutant_setup was called.
# @arg $1 script — sed script changing the copy
# @stdout the path of the mutated copy
# @return 0 on success, 1 when the copy cannot be written
_act_mutant_copy() {
  sed -e "$1" "$_ACT_YML" > "${YS_MUT_DIR}/mutant.yml" || return 1
  echo "${YS_MUT_DIR}/mutant.yml"
}

##
# Write a copy of the YAML file into the yaml-step temp dir (YS_MUT_DIR) with
# the `with:` child `<key>` of the named step set to the given value: an
# existing `<key>:` line is replaced; otherwise the line is added right after
# `with:`, at the indentation of the other with: children (`with:` + 2 when
# it has none).
# Requires: ys_mutant_setup was called.
# @arg $1 key — key under with: (e.g. ref, token)
# @arg $2 name — step name (e.g. checkout)
# @arg $3 value — value, written verbatim
# @arg $4 yml — path of the source YAML file
# @stdout the path of the mutated copy
# @return 0 on success, 1 when not exactly one step has that name, the step
#   has no with:, or the copy cannot be written
_act_mutant_set_with() {
  YS_VALUE="$3" gawk -v key="$1" -v want="$2" -e "$_YS_WALK_AWK" -e '
    END {
      s = ys_step(want); w = at[s, "with"]
      if (!w) exit 1
      n = at[s, "with." key]; c = ind[s, "with"] + 2
      for (k in ind) {
        split(k, p, SUBSEP)
        if (p[1] == s && p[2] ~ /^with\./) { c = ind[k]; break }
      }
      while ((getline line < FILENAME) > 0) {
        if (++i != n) print line
        if (i == n || (!n && i == w)) printf "%*s%s: %s\n", c, "", key, ENVIRON["YS_VALUE"]
      }
    }
  ' "$4" > "${YS_MUT_DIR}/mutant.yml" || return 1
  echo "${YS_MUT_DIR}/mutant.yml"
}

# --- テスト本体 ---
##
# action.yml of the internal composite action _ca-checkout-repos.
# Static checks on the metadata, inputs, outputs and runs steps.
Describe 'T-CCR-ACTCCR: _ca-checkout-repos/action.yml'
  ##
  # The real action.yml, read as text.
  Describe 'Given: _ca-checkout-repos/action.yml is read as static text'
    Describe 'When: the top-level metadata is inspected'
      Describe 'Then: [N-013-01:T-01-01] - name, description and runs.using identify an internal composite action'
        It '[Normal] T-CCR-ACTCCR-01: name は _ca-checkout-repos である'
          When call _act_top_value name
          The output should equal '_ca-checkout-repos'
        End

        It '[Normal] T-CCR-ACTCCR-02: description は空でない'
          When call _act_top_value description
          The output should not be blank
        End

        It '[Normal] T-CCR-ACTCCR-03: runs.using は composite である'
          When call _act_runs_using
          The output should equal 'composite'
        End
      End
    End

    Describe 'When: the top-level inputs section is inspected'
      Describe 'Then: [N-013-01:T-01-02] - inputs declares repo and path as required and version and version-required as optional inputs'
        It '[Normal] T-CCR-ACTCCR-04: inputs は path, repo, version, version-required の 4 つである'
          When call _act_input_names
          The output should equal "$_ACT_INPUT_NAMES"
        End

        It '[Normal] T-CCR-ACTCCR-05: repo と path 以外の input は required: false である'
          When call _act_inputs_not_equal required false
          The status should be success
          The output should equal "$(printf 'path\nrepo')"
        End

        It '[Normal] T-CCR-ACTCCR-06: どの input も空でない description を持つ'
          When call _act_inputs_without_description
          The status should be success
          The output should be blank
        End

        It '[Normal] T-CCR-ACTCCR-07: version-required の default の生テキストは "false" である'
          When call _act_input_raw_field version-required default
          The output should equal '"false"'
        End

        It '[Normal] T-CCR-ACTCCR-08: version の description は v<X>.<Y>.<Z> タグであることを示す'
          When call _act_input_field version description
          The output should include 'v<X>.<Y>.<Z>'
        End

        It '[Normal] T-CCR-ACTCCR-09: version の description は空ならデフォルトブランチであることを示す'
          When call _act_input_field version description
          The output should include 'default branch'
        End

        It '[Normal] T-CCR-ACTCCR-10: path の description はワークスペース相対パスのみであることを示す'
          When call _act_input_field path description
          The output should include 'workspace-relative'
        End
      End

      Describe 'Then: [N-013-01:T-01-03] - repo and path are required without a default; version defaults to an explicit empty string'
        It '[Edge] T-CCR-ACTCCR-11: repo は required: true で default を持たない'
          When call _act_input_field repo required
          The output should equal 'true'
        End

        It '[Edge] T-CCR-ACTCCR-12: version の default の生テキストは "" である'
          When call _act_input_raw_field version default
          The output should equal '""'
        End

        It '[Edge] T-CCR-ACTCCR-13: path は required: true で default を持たない'
          When call _act_input_field path required
          The output should equal 'true'
        End

        It '[Edge] T-CCR-ACTCCR-77: path は default を持たない'
          When call _act_input_raw_field path default
          The output should be blank
        End
      End

      Describe 'Then: [N-013-01:T-01-04] - inputs declares no legacy security-version / latest-version input'
        It '[Error] T-CCR-ACTCCR-14: security-version input は存在しない'
          When call _act_input_block security-version
          The status should be success
          The output should be blank
        End

        It '[Error] T-CCR-ACTCCR-15: latest-version input は存在しない'
          When call _act_input_block latest-version
          The status should be success
          The output should be blank
        End
      End
    End

    Describe 'When: the top-level outputs section is inspected'
      Describe 'Then: [N-013-01:T-01-05] - outputs exposes checked-out from the report step'
        It '[Normal] T-CCR-ACTCCR-16: outputs は checked-out を含む'
          When call _act_has_output checked-out
          The output should equal 'present'
        End

        It '[Normal] T-CCR-ACTCCR-17: checked-out は空でない description を持つ'
          When call _act_output_field checked-out description
          The output should not be blank
        End

        # shellcheck disable=SC2016
        It '[Normal] T-CCR-ACTCCR-18: checked-out の value は ${{ steps.report.outputs.checked-out }} である'
          When call _act_output_field checked-out value
          The output should equal "$_ACT_CHECKED_OUT_VALUE"
        End
      End
    End

    Describe 'When: the runs steps are inspected'
      Describe 'Then: [N-013-01:T-01-06] - steps run in the order validate-inputs, checkout, checkout-error, report'
        It '[Normal] T-CCR-ACTCCR-19: runs.steps の name はファイル順に validate-inputs, checkout, checkout-error, report である'
          When call _act_step_names
          The output should equal "$_ACT_STEP_NAMES"
        End

        It '[Normal] T-CCR-ACTCCR-20: 最初の step は validate-inputs である'
          When call _act_first_step
          The output should equal 'validate-inputs'
        End
      End

      Describe 'Then: [N-013-02:T-01-01] - validate-inputs has id validate-inputs, shell bash and runs only validate-inputs.sh'
        It '[Normal] T-CCR-ACTCCR-21: validate-inputs の id は validate-inputs である'
          When call ys_step_value id validate-inputs "$_ACT_YML"
          The output should equal 'validate-inputs'
        End

        It '[Normal] T-CCR-ACTCCR-22: validate-inputs の shell は bash である'
          When call ys_step_value shell validate-inputs "$_ACT_YML"
          The output should equal 'bash'
        End

        It '[Normal] T-CCR-ACTCCR-23: validate-inputs の run は validate-inputs.sh の呼び出しだけである'
          When call ys_step_run validate-inputs "$_ACT_YML"
          The output should equal "$_ACT_VALIDATE_RUN"
        End
      End

      Describe 'Then: [N-013-02:T-01-02] - validate-inputs receives each input through env'
        # shellcheck disable=SC2016
        It '[Normal] T-CCR-ACTCCR-24: validate-inputs の env INPUT_REPO は ${{ inputs.repo }} である'
          When call ys_step_env INPUT_REPO validate-inputs "$_ACT_YML"
          The output should equal '${{ inputs.repo }}'
        End

        # shellcheck disable=SC2016
        It '[Normal] T-CCR-ACTCCR-25: validate-inputs の env INPUT_VERSION は ${{ inputs.version }} である'
          When call ys_step_env INPUT_VERSION validate-inputs "$_ACT_YML"
          The output should equal '${{ inputs.version }}'
        End

        # shellcheck disable=SC2016
        It '[Normal] T-CCR-ACTCCR-26: validate-inputs の env INPUT_PATH は ${{ inputs.path }} である'
          When call ys_step_env INPUT_PATH validate-inputs "$_ACT_YML"
          The output should equal '${{ inputs.path }}'
        End

        # shellcheck disable=SC2016
        It '[Normal] T-CCR-ACTCCR-27: validate-inputs の env INPUT_VERSION_REQUIRED は ${{ inputs.version-required }} である'
          When call ys_step_env INPUT_VERSION_REQUIRED validate-inputs "$_ACT_YML"
          The output should equal '${{ inputs.version-required }}'
        End
      End

      Describe 'Then: [N-013-02:T-01-03] - validate-inputs has no inline inputs expression and no continue-on-error'
        # shellcheck disable=SC2016
        It '[Error] T-CCR-ACTCCR-28: validate-inputs の run に ${{ inputs. の直接展開がない'
          When call ys_step_run validate-inputs "$_ACT_YML"
          The status should be success
          The output should not include '${{ inputs.'
        End

        It '[Error] T-CCR-ACTCCR-29: validate-inputs に continue-on-error キーがない'
          When call ys_step_has_key continue-on-error validate-inputs "$_ACT_YML"
          The status should equal 1
        End
      End

      Describe 'Then: [N-013-03:T-01-01] - checkout is the second step and is pinned to actions/checkout v7.0.1 by full SHA'
        It '[Normal] T-CCR-ACTCCR-32: 2 番目の step の name は checkout である'
          When call _act_step_name_at 2
          The output should equal 'checkout'
        End

        It '[Normal] T-CCR-ACTCCR-33: checkout の id は checkout である'
          When call ys_step_value id checkout "$_ACT_YML"
          The output should equal 'checkout'
        End

        It '[Normal] T-CCR-ACTCCR-34: checkout の uses は末尾コメントを除くと actions/checkout の SHA 固定参照である'
          When call _act_uses_ref checkout
          The output should equal "$_ACT_CHECKOUT_USES"
        End
      End

      Describe 'Then: [N-013-03:T-01-02] - checkout with: passes the inputs and fixed safe settings'
        # shellcheck disable=SC2016
        It '[Normal] T-CCR-ACTCCR-35: checkout の with.repository は ${{ inputs.repo }} である'
          When call _act_step_with repository checkout
          The output should equal '${{ inputs.repo }}'
        End

        # shellcheck disable=SC2016
        It '[Normal] T-CCR-ACTCCR-36: checkout の with.ref は version のタグ ref、自リポジトリなら default branch、それ以外は空の順である'
          When call _act_step_with ref checkout
          The output should equal "$_ACT_CHECKOUT_REF"
        End

        # shellcheck disable=SC2016
        It '[Normal] T-CCR-ACTCCR-37: checkout の with.path は ${{ inputs.path }} である'
          When call _act_step_with path checkout
          The output should equal '${{ inputs.path }}'
        End

        It '[Normal] T-CCR-ACTCCR-38: checkout の with.fetch-depth は 1 である'
          When call _act_step_with fetch-depth checkout
          The output should equal '1'
        End

        It '[Normal] T-CCR-ACTCCR-39: checkout の with.persist-credentials は false である'
          When call _act_step_with persist-credentials checkout
          The output should equal 'false'
        End
      End

      Describe 'Then: [N-013-03:T-01-03] - checkout has no token, no error suppression and no forced run; it is the only uses step'
        It '[Error] T-CCR-ACTCCR-40: checkout に with.token がない'
          When call _act_step_with token checkout
          The status should be success
          The output should be blank
        End

        It '[Error] T-CCR-ACTCCR-41: checkout に continue-on-error キーがない'
          When call ys_step_has_key continue-on-error checkout "$_ACT_YML"
          The status should equal 1
        End

        It '[Error] T-CCR-ACTCCR-42: checkout の if: は step の実行を強制しない'
          When call _act_if_forces_run checkout
          The output should equal 'not-forced'
        End

        It '[Error] T-CCR-ACTCCR-43: uses: を持つ step は checkout だけである'
          When call _act_uses_steps
          The output should equal 'checkout'
        End
      End

      Describe 'Then: [N-028-01:T-01-01] - checkout-error reports the tag and repository of a failed checkout'
        It '[Normal] T-CCR-ACTCCR-78: checkout-error の shell は bash である'
          When call ys_step_value shell checkout-error "$_ACT_YML"
          The output should equal 'bash'
        End

        # shellcheck disable=SC2016
        It '[Normal] T-CCR-ACTCCR-79: checkout-error の env INPUT_REPO は ${{ inputs.repo }} である'
          When call ys_step_env INPUT_REPO checkout-error "$_ACT_YML"
          The output should equal '${{ inputs.repo }}'
        End

        # shellcheck disable=SC2016
        It '[Normal] T-CCR-ACTCCR-80: checkout-error の env INPUT_VERSION は ${{ inputs.version }} である'
          When call ys_step_env INPUT_VERSION checkout-error "$_ACT_YML"
          The output should equal '${{ inputs.version }}'
        End
      End

      Describe 'Then: [N-028-01:T-01-02] - checkout-error has no inline inputs expression and no continue-on-error'
        # shellcheck disable=SC2016
        It '[Error] T-CCR-ACTCCR-84: checkout-error の run に ${{ inputs. の直接展開がない'
          When call ys_step_run checkout-error "$_ACT_YML"
          The status should be success
          The output should not include '${{ inputs.'
        End

        It '[Error] T-CCR-ACTCCR-85: checkout-error に continue-on-error キーがない'
          When call ys_step_has_key continue-on-error checkout-error "$_ACT_YML"
          The status should equal 1
        End
      End

      Describe 'Then: [N-028-01:T-01-03] - checkout-error is skipped for an empty version (default branch)'
        It '[Edge] T-CCR-ACTCCR-86: checkout-error の if: は checkout の失敗かつ version が空でない場合だけを指す'
          When call ys_step_value if checkout-error "$_ACT_YML"
          The output should equal "$_ACT_CHECKOUT_ERROR_IF"
        End
      End

      Describe 'Then: [N-013-04:T-01-01] - report has id report and shell bash'
        It '[Normal] T-CCR-ACTCCR-53: report の id は report である'
          When call ys_step_value id report "$_ACT_YML"
          The output should equal 'report'
        End

        It '[Normal] T-CCR-ACTCCR-54: report の shell は bash である'
          When call ys_step_value shell report "$_ACT_YML"
          The output should equal 'bash'
        End
      End

      Describe 'Then: [N-013-04:T-01-02] - report receives repo, version and path only through env'
        # shellcheck disable=SC2016
        It '[Normal] T-CCR-ACTCCR-55: report の env INPUT_REPO は ${{ inputs.repo }} である'
          When call ys_step_env INPUT_REPO report "$_ACT_YML"
          The output should equal '${{ inputs.repo }}'
        End

        # shellcheck disable=SC2016
        It '[Normal] T-CCR-ACTCCR-56: report の env INPUT_VERSION は ${{ inputs.version }} である'
          When call ys_step_env INPUT_VERSION report "$_ACT_YML"
          The output should equal '${{ inputs.version }}'
        End

        # shellcheck disable=SC2016
        It '[Normal] T-CCR-ACTCCR-57: report の env INPUT_PATH は ${{ inputs.path }} である'
          When call ys_step_env INPUT_PATH report "$_ACT_YML"
          The output should equal '${{ inputs.path }}'
        End
      End

      Describe 'Then: [N-013-04:T-01-03] - report has no inline inputs expression and no continue-on-error'
        # shellcheck disable=SC2016
        It '[Error] T-CCR-ACTCCR-58: report の run に ${{ inputs. の直接展開がない'
          When call ys_step_run report "$_ACT_YML"
          The status should be success
          The output should not include '${{ inputs.'
        End

        It '[Error] T-CCR-ACTCCR-59: report に continue-on-error キーがない'
          When call ys_step_has_key continue-on-error report "$_ACT_YML"
          The status should equal 1
        End
      End
    End
  End

  ##
  # The run: body of the report step, read from the real action.yml and run
  # with bash; GITHUB_OUTPUT is a fresh temp file for each example.
  Describe 'Given: the report step run body is executed with env and a temporary GITHUB_OUTPUT'
    BeforeEach '_act_report_setup'
    AfterEach '_act_report_teardown'

    Describe 'When: a non-empty version is given'
      Describe 'Then: [N-013-04:T-01-04] - report writes and logs <repo>@<version> / <path>'
        It '[Normal] T-CCR-ACTCCR-60: GITHUB_OUTPUT に checked-out=<repo>@<version> / <path> が書かれる'
          When call _act_report_output aglabo/global-configs v0.0.1 configs/security-configs
          The status should be success
          The output should equal 'checked-out=aglabo/global-configs@v0.0.1 / configs/security-configs'
        End

        It '[Normal] T-CCR-ACTCCR-61: 標準出力は <repo>@<version> / <path> の 1 行だけである'
          When call _act_run_report aglabo/global-configs v0.0.1 configs/security-configs
          The status should be success
          The lines of output should equal 1
          The output should equal 'aglabo/global-configs@v0.0.1 / configs/security-configs'
        End
      End
    End

    Describe 'When: version is empty (default branch)'
      Describe 'Then: [N-013-05:T-01-01] - report uses latest as the tag'
        It '[Normal] T-CCR-ACTCCR-63: version が空なら GITHUB_OUTPUT に checked-out=<repo>@latest / <path> が書かれる'
          When call _act_report_output aglabo/global-configs '' configs/global-configs
          The status should be success
          The output should equal 'checked-out=aglabo/global-configs@latest / configs/global-configs'
        End

        It '[Normal] T-CCR-ACTCCR-64: version が空なら標準出力は <repo>@latest / <path> の 1 行だけである'
          When call _act_run_report aglabo/global-configs '' configs/global-configs
          The status should be success
          The lines of output should equal 1
          The output should equal 'aglabo/global-configs@latest / configs/global-configs'
        End
      End
    End

    Describe 'When: it runs from another cwd with GITHUB_WORKSPACE set'
      BeforeEach '_act_cwd_setup'
      AfterEach '_act_cwd_teardown'

      Describe 'Then: [N-013-04:T-01-05] - path is reported as given, not as an absolute path'
        It '[Edge] T-CCR-ACTCCR-62: 別の cwd と GITHUB_WORKSPACE があっても path は入力のまま報告される'
          When call _act_run_report_in "$_ACT_CWD" aglabo/global-configs v0.0.1 configs/security-configs
          The status should be success
          The output should equal 'aglabo/global-configs@v0.0.1 / configs/security-configs'
        End
      End
    End
  End

  ##
  # The run: body of the checkout-error step, read from the real action.yml and
  # run with bash.
  Describe 'Given: the checkout-error step run body is executed with env'
    Describe 'When: the checkout of a non-existent tag has failed'
      Describe 'Then: [N-028-01:T-01-01] - checkout-error reports the tag and repository of a failed checkout'
        It '[Normal] T-CCR-ACTCCR-81: タグ名と repo を含む ::error:: 行を 1 行だけ出力して exit 1 する'
          When call _act_run_checkout_error aglabo/global-configs v999.999.999
          The status should equal 1
          The lines of output should equal 1
          The output should equal "::error::version: could not check out tag 'v999.999.999' of aglabo/global-configs. Check that the tag exists and the repository is readable."
        End
      End
    End
  End

  ##
  # A temp copy of action.yml with one thing broken; the static checks above
  # must turn RED on it. The source action.yml is never changed.
  Describe 'Given: a mutated temporary copy of action.yml'
    BeforeEach 'ys_mutant_setup'
    AfterEach 'ys_mutant_teardown'

    Describe 'When: the validate-inputs step checks run against a broken copy'
      Describe 'Then: [N-013-02:T-01-04] - the static readers turn RED when the step is broken'
        It '[Error] T-CCR-ACTCCR-30: validate-inputs に continue-on-error: true を足したコピーは検出される'
          _mut=$(ys_mutant_add_key continue-on-error validate-inputs true "$_ACT_YML")
          When call ys_step_value continue-on-error validate-inputs "$_mut"
          The status should be success
          The output should equal 'true'
        End

        It '[Error] T-CCR-ACTCCR-74: validate-inputs に値が空の continue-on-error: を足したコピーも検出される'
          _mut=$(ys_mutant_add_key continue-on-error validate-inputs '' "$_ACT_YML")
          When call ys_step_has_key continue-on-error validate-inputs "$_mut"
          The status should be success
        End

        It '[Error] T-CCR-ACTCCR-31: env INPUT_PATH を消したコピーは env の検査と一致しない'
          _mut=$(ys_mutant_del_env INPUT_PATH validate-inputs "$_ACT_YML")
          When call ys_step_env INPUT_PATH validate-inputs "$_mut"
          The status should be success
          The output should be blank
        End
      End

      Describe 'Then: [N-013-06:T-01-03] - the env and run checks no longer match a broken validate-inputs step'
        It '[Error] T-CCR-ACTCCR-68: validate-inputs の env INPUT_VERSION を消したコピーは env の検査と一致しない'
          _mut=$(ys_mutant_del_env INPUT_VERSION validate-inputs "$_ACT_YML")
          When call ys_step_env INPUT_VERSION validate-inputs "$_mut"
          The status should be success
          The output should be blank
        End

        # shellcheck disable=SC2016
        It '[Error] T-CCR-ACTCCR-69: validate-inputs の run が別のスクリプトを呼ぶコピーは run 行の検査と一致しない'
          _mut=$(_act_mutant_copy 's/scripts\/validate-inputs\.sh/scripts\/other.sh/')
          When call ys_step_run validate-inputs "$_mut"
          The status should be success
          The output should not equal "$_ACT_VALIDATE_RUN"
          The output should equal 'bash "${GITHUB_ACTION_PATH}/scripts/other.sh"'
        End
      End
    End

    Describe 'When: the step order reader runs against a copy with the runs section indented deeper'
      Describe 'Then: [N-013-07:T-01-01] - the step order does not depend on the runs indentation'
        It '[Edge] T-CCR-ACTCCR-72: runs を 2 スペース深くインデントしたコピーでも step 順は validate-inputs, checkout, checkout-error, report である'
          _mut=$(ys_mutant_reindent "$_ACT_YML")
          When call _act_step_names "$_mut"
          The status should be success
          The output should equal "$_ACT_STEP_NAMES"
          The contents of file "$_mut" should include '    using: composite'
        End
      End
    End

    Describe 'When: the checkout step readers run against boundary-form copies'
      Describe 'Then: [N-013-03:T-01-04] - the readers handle the uses comment and if: expression forms'
        It '[Edge] T-CCR-ACTCCR-44: uses の末尾コメントを消したコピーでも SHA 固定参照と一致する'
          _mut=$(_act_mutant_copy 's/^\(      uses: [^ ]*\) # v7\.0\.1$/\1/')
          When call _act_uses_ref checkout "$_mut"
          The output should equal "$_ACT_CHECKOUT_USES"
        End

        # shellcheck disable=SC2016
        It '[Edge] T-CCR-ACTCCR-45: checkout に if: ${{ always() }} を足したコピーは実行強制と判定される'
          _mut=$(ys_mutant_add_key if checkout '${{ always() }}' "$_ACT_YML")
          When call _act_if_forces_run checkout "$_mut"
          The output should equal 'forced'
        End

        It '[Edge] T-CCR-ACTCCR-46: checkout に if: failure() を足したコピーは実行強制と判定される'
          _mut=$(ys_mutant_add_key if checkout 'failure()' "$_ACT_YML")
          When call _act_if_forces_run checkout "$_mut"
          The output should equal 'forced'
        End

        It '[Edge] T-CCR-ACTCCR-47: checkout に if: success() を足したコピーは実行強制と判定されない'
          _mut=$(ys_mutant_add_key if checkout 'success()' "$_ACT_YML")
          When call _act_if_forces_run checkout "$_mut"
          The output should equal 'not-forced'
        End
      End

      Describe 'Then: [N-013-07:T-01-02] - the exact pin check ignores only whitespace and a trailing # comment'
        # Unlike T-CCR-ACTCCR-44, the separating space stays: the uses: line ends
        # in trailing whitespace after the SHA.
        It '[Edge] T-CCR-ACTCCR-73: uses のコメント文字列 # v7.0.1 だけを消した (末尾空白が残る) コピーでも SHA 固定参照と一致する'
          _mut=$(_act_mutant_copy 's/# v7\.0\.1$//')
          When call _act_uses_ref checkout "$_mut"
          The status should be success
          The output should equal "$_ACT_CHECKOUT_USES"
          The contents of file "$_mut" should include "uses: ${_ACT_CHECKOUT_USES} "
        End
      End
    End

    Describe 'When: the checkout step checks run against a broken copy'
      Describe 'Then: [N-013-03:T-01-05] - the static readers turn RED when the checkout step is broken'
        # shellcheck disable=SC2016
        It "[Error] T-CCR-ACTCCR-48: checkout の ref を \${{ inputs.version || 'main' }} にしたコピーは検出される"
          _mut=$(_act_mutant_set_with ref checkout "\${{ inputs.version || 'main' }}" "$_ACT_YML")
          When call _act_step_with ref checkout "$_mut"
          The status should be success
          The output should not equal "$_ACT_CHECKOUT_REF"
          The output should equal "\${{ inputs.version || 'main' }}"
        End

        # shellcheck disable=SC2016
        It '[Error] T-CCR-ACTCCR-87: ref から自リポジトリの条件を消したコピーは ref の検査と一致しない'
          _mut=$(_act_mutant_copy 's/inputs\.repo == github\.repository && //')
          When call _act_step_with ref checkout "$_mut"
          The status should be success
          The output should not equal "$_ACT_CHECKOUT_REF"
          The output should equal "\${{ (inputs.version && format('refs/tags/{0}', inputs.version)) || (github.event.repository.default_branch) || '' }}"
        End

        # shellcheck disable=SC2016
        It '[Error] T-CCR-ACTCCR-88: ref を ${{ inputs.version }} だけに戻したコピーは ref の検査と一致しない'
          _mut=$(_act_mutant_copy 's/^\(        ref: \).*$/\1${{ inputs.version }}/')
          When call _act_step_with ref checkout "$_mut"
          The status should be success
          The output should not equal "$_ACT_CHECKOUT_REF"
          The output should equal '${{ inputs.version }}'
          The contents of file "$_ACT_YML" should include "ref: ${_ACT_CHECKOUT_REF}"
        End

        # a bare version name lets a branch named like the tag win
        It '[Error] T-CCR-ACTCCR-89: ref の version を素の名前 (refs/tags/ なし) にしたコピーは検出される'
          _mut=$(_act_mutant_copy 's/(inputs\.version && format([^)]*)) ||/inputs.version ||/')
          When call _act_step_with ref checkout "$_mut"
          The status should be success
          The output should not equal "$_ACT_CHECKOUT_REF"
          The output should equal "\${{ inputs.version || (inputs.repo == github.repository && github.event.repository.default_branch) || '' }}"
          The contents of file "$_ACT_YML" should include "ref: ${_ACT_CHECKOUT_REF}"
        End

        # shellcheck disable=SC2016
        It '[Error] T-CCR-ACTCCR-49: checkout の with: に token を足したコピーは検出される'
          _mut=$(_act_mutant_set_with token checkout '${{ github.token }}' "$_ACT_YML")
          When call _act_step_with token checkout "$_mut"
          The status should be success
          The output should equal '${{ github.token }}'
        End

        It '[Error] T-CCR-ACTCCR-50: checkout に continue-on-error: true を足したコピーは検出される'
          _mut=$(ys_mutant_add_key continue-on-error checkout true "$_ACT_YML")
          When call ys_step_value continue-on-error checkout "$_mut"
          The status should be success
          The output should equal 'true'
        End

        It '[Error] T-CCR-ACTCCR-75: checkout に値が空の continue-on-error: を足したコピーも検出される'
          _mut=$(ys_mutant_add_key continue-on-error checkout '' "$_ACT_YML")
          When call ys_step_has_key continue-on-error checkout "$_mut"
          The status should be success
        End

        It '[Error] T-CCR-ACTCCR-51: checkout に if: always() を足したコピーは検出される'
          _mut=$(ys_mutant_add_key if checkout 'always()' "$_ACT_YML")
          When call _act_if_forces_run checkout "$_mut"
          The output should equal 'forced'
        End

        It '[Error] T-CCR-ACTCCR-52: report に uses: を足したコピーは uses step が 2 つと検出される'
          _mut=$(ys_mutant_add_key uses report "$_ACT_CHECKOUT_USES" "$_ACT_YML")
          When call _act_uses_steps "$_mut"
          The output should equal 'checkout report'
        End
      End

      Describe 'Then: [N-013-06:T-01-02] - the exact SHA pin check no longer matches a copy with a changed checkout ref'
        It '[Error] T-CCR-ACTCCR-66: actions/checkout@v4 に戻したコピーは SHA 固定参照の検査と一致しない'
          _mut=$(_act_mutant_copy 's/actions\/checkout@[0-9a-f]\{40\}/actions\/checkout@v4/')
          When call _act_uses_ref checkout "$_mut"
          The output should not equal "$_ACT_CHECKOUT_USES"
          The output should equal 'actions/checkout@v4'
        End

        It '[Error] T-CCR-ACTCCR-67: SHA の後に @v4 を足したコピーは SHA 固定参照の検査と一致しない'
          _mut=$(_act_mutant_copy 's/\(actions\/checkout@[0-9a-f]\{40\}\)/\1@v4/')
          When call _act_uses_ref checkout "$_mut"
          The output should not equal "$_ACT_CHECKOUT_USES"
          The output should equal "${_ACT_CHECKOUT_USES}@v4"
        End
      End
    End

    Describe 'When: the checkout-error step checks run against a broken copy'
      Describe 'Then: [N-028-01:T-01-02] - the static readers no longer match a broken checkout-error step'
        It '[Error] T-CCR-ACTCCR-82: checkout-error の if: を消したコピーは if の検査と一致しない'
          _mut=$(_act_mutant_copy '/^      id: checkout-error$/,/^      shell:/{/^      if:/d;}')
          When call ys_step_value if checkout-error "$_mut"
          The status should be success
          The output should be blank
          The contents of file "$_ACT_YML" should include "if: ${_ACT_CHECKOUT_ERROR_IF}"
        End

        It '[Error] T-CCR-ACTCCR-83: checkout-error の env INPUT_VERSION を消したコピーは env の検査と一致しない'
          _mut=$(ys_mutant_del_env INPUT_VERSION checkout-error "$_ACT_YML")
          When call ys_step_env INPUT_VERSION checkout-error "$_mut"
          The status should be success
          The output should be blank
        End
      End
    End

    Describe 'When: the inputs section check runs against a broken copy'
      Describe 'Then: [N-013-06:T-01-01] - the input-set check no longer matches a copy with an input removed'
        It '[Error] T-CCR-ACTCCR-65: path input を消したコピーは input 集合の検査と一致しない'
          _mut=$(_act_mutant_copy '/^  path:$/,/^    required: true$/d')
          When call _act_input_names "$_mut"
          The status should be success
          The output should not equal "$_ACT_INPUT_NAMES"
          The output should not include 'path'
        End
      End
    End

    Describe 'When: the report step checks run against a broken copy'
      Describe 'Then: [N-013-06:T-01-04] - the report step checks detect a broken copy'
        It '[Error] T-CCR-ACTCCR-70: report に continue-on-error: true を足したコピーは検出される'
          _mut=$(ys_mutant_add_key continue-on-error report true "$_ACT_YML")
          When call ys_step_value continue-on-error report "$_mut"
          The status should be success
          The output should equal 'true'
        End

        It '[Error] T-CCR-ACTCCR-76: report に値が空の continue-on-error: を足したコピーも検出される'
          _mut=$(ys_mutant_add_key continue-on-error report '' "$_ACT_YML")
          When call ys_step_has_key continue-on-error report "$_mut"
          The status should be success
        End

        # shellcheck disable=SC2016
        It '[Error] T-CCR-ACTCCR-71: report の run に ${{ inputs.version }} を書いたコピーは直接展開と検出される'
          _mut=$(_act_mutant_copy 's/tag="\${INPUT_VERSION:-latest}"/tag="${{ inputs.version }}"/')
          When call ys_step_run report "$_mut"
          The status should be success
          The output should include '${{ inputs.'
          The output should include 'tag="${{ inputs.version }}"'
        End
      End
    End
  End
End
