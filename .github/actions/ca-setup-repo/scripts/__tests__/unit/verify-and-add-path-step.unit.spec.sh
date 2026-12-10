#!/usr/bin/env bash
# src: .github/actions/ca-setup-repo/scripts/__tests__/unit/verify-and-add-path-step.unit.spec.sh
# @(#) : static checks for ca-setup-repo/action.yml (env and call of verify-and-add-path)
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash
# shellcheck disable=SC1107

# Test suite for action.yml
# Module: composite-action/setup-tool-repo (test_scope SR)
# Target: ca-setup-repo/action.yml, step verify-and-add-path wiring (static checks)

# --- テスト対象 ---
# The YAML is read as text, not executed: action.yml itself is not Included
_VAE_YML="${SHELLSPEC_PROJECT_ROOT}/.github/actions/ca-setup-repo/action.yml"

# --- 内部ヘルパー ---
# 定数
# The step under test; the default step of the readers below
_VAE_STEP='verify-and-add-path'
# The call line of the step; its argument order keeps .repo = <repo>@<ref> (normal case)
# shellcheck disable=SC2016
_VAE_CALL='verify_and_add_path "${PATH_DIR}" "${REPO}" "${REF}"'

# 関数
Include "${SHELLSPEC_PROJECT_ROOT}/.github/actions/ca-setup-repo/scripts/__tests__/helpers/yaml-step.sh"

##
# Print the value of an env var of a runs step (see ys_step_env).
# @arg $1 var — env var name (e.g. REF)
# @arg $2 name — step name (default: _VAE_STEP)
# @arg $3 yml — path of the YAML file (default: _VAE_YML)
# @stdout the value (blank when the step has no such env var)
# @return 0 on success, 1 when the file does not exist or no step has that name
_vae_env() {
  ys_step_env "$1" "${2:-$_VAE_STEP}" "${3:-$_VAE_YML}"
}

##
# Print the run: command of a runs step (see ys_step_run).
# @arg $1 name — step name (default: _VAE_STEP)
# @arg $2 yml — path of the YAML file (default: _VAE_YML)
# @stdout the command (blank when the step has no run:)
# @return 0 on success, 1 when the file does not exist or no step has that name
_vae_run() {
  ys_step_run "${1:-$_VAE_STEP}" "${2:-$_VAE_YML}"
}

##
# Check that the run: command of step verify-and-add-path has the given line
# as a whole line (a commented-out or changed line does not count).
# @arg $1 line — the expected command line
# @return 0 when the line is present, 1 otherwise
_vae_run_has_line() {
  _vae_run | grep -qxF -- "$1"
}

##
# Write a copy of the real action.yml with the value of an env var of step
# verify-and-add-path replaced (see ys_mutant_set_env).
# Requires: ys_mutant_setup was called.
# @arg $1 var — env var name (e.g. REF)
# @arg $2 value — new value, written verbatim
# @stdout the path of the mutated copy
# @return 0 on success, 1 when the copy cannot be written
_vae_mutant_set_env() {
  ys_mutant_set_env "$1" "$_VAE_STEP" "$2" "$_VAE_YML"
}

##
# Write a copy of the real action.yml without an env var of step
# verify-and-add-path (see ys_mutant_del_env).
# Requires: ys_mutant_setup was called.
# @arg $1 var — env var name (e.g. SKIP_REPO)
# @stdout the path of the mutated copy
# @return 0 on success, 1 when the copy cannot be written
_vae_mutant_del_env() {
  ys_mutant_del_env "$1" "$_VAE_STEP" "$_VAE_YML"
}

# --- テスト本体 ---
##
# action.yml of the public composite action ca-setup-repo.
# Static checks that step verify-and-add-path still passes REPO, PATH_DIR,
# REF and SKIP_REPO and calls verify_and_add_path with PATH_DIR, REPO, REF,
# so the .repo file keeps the format <repo>@<ref>.
Describe 'T-SR-VAESR: ca-setup-repo/action.yml verify-and-add-path step wiring'
  ##
  # The real action.yml, read as text.
  Describe 'Given: ca-setup-repo/action.yml is read as static text'
    Describe 'When: the env of step verify-and-add-path is read'
      Describe 'Then: [T-01-01] - verify-and-add-path passes the inputs and the skip output as before'
        # shellcheck disable=SC2016
        It '[Normal] T-SR-VAESR-01: env REPO は ${{ inputs.repo }} を渡す'
          When call _vae_env REPO
          The status should be success
          The output should equal "\${{ inputs.repo }}"
        End

        # shellcheck disable=SC2016
        It '[Normal] T-SR-VAESR-02: env PATH_DIR は ${{ inputs.path }} を渡す'
          When call _vae_env PATH_DIR
          The status should be success
          The output should equal "\${{ inputs.path }}"
        End

        # shellcheck disable=SC2016
        It '[Normal] T-SR-VAESR-03: env REF は ${{ inputs.ref }} を渡す'
          When call _vae_env REF
          The status should be success
          The output should equal "\${{ inputs.ref }}"
        End

        It '[Normal] T-SR-VAESR-04: env SKIP_REPO は check-existing-repo の skip 出力を渡す'
          When call _vae_env SKIP_REPO
          The status should be success
          The output should equal "\${{ steps.check-existing-repo.outputs.skip }}"
        End
      End
    End

    Describe 'When: the run of step verify-and-add-path is read'
      Describe 'Then: [T-01-01] - verify-and-add-path calls verify_and_add_path as before'
        It '[Normal] T-SR-VAESR-05: run は verify_and_add_path を PATH_DIR, REPO, REF の順で呼ぶ'
          When call _vae_run_has_line "$_VAE_CALL"
          The status should be success
        End
      End
    End

    Describe 'When: the env of a step that does not exist is read'
      Describe 'Then: [T-01-02] - a missing step is an error, not a blank env var'
        It '[Error] T-SR-VAESR-06: 存在しない step 名では失敗し何も出力しない'
          When call _vae_env REF no-such-step
          The status should be failure
          The output should be blank
        End
      End
    End

    Describe 'When: a direct step key of step verify-and-add-path is read as an env var'
      Describe 'Then: [T-01-03] - the env reader stays inside the env: mapping'
        It '[Edge] T-SR-VAESR-10: step 直下のキー shell は env 変数として読まれない'
          When call _vae_env shell
          The status should be success
          The output should be blank
        End
      End
    End

    Describe 'When: the env REF of step check-existing-repo is read'
      Describe 'Then: [T-01-03] - the env reader does not leak values from neighbor steps'
        It '[Edge] T-SR-VAESR-11: REF を持たない check-existing-repo では前後の step の REF を読まない'
          When call _vae_env REF check-existing-repo
          The status should be success
          The output should be blank
        End
      End
    End

    Describe 'When: the run of step checkout-repo is read'
      Describe 'Then: [T-01-03] - a step without run: reads as blank'
        It '[Edge] T-SR-VAESR-12: uses: だけで run: を持たない checkout-repo では run が空で読める'
          When call _vae_run checkout-repo
          The status should be success
          The output should be blank
        End
      End
    End
  End

  ##
  # Temp copies of action.yml with the env of verify-and-add-path changed; the
  # reader must see the change, so the normal cases are not vacuous.
  Describe 'Given: a temporary copy of action.yml with the env of verify-and-add-path changed'
    BeforeEach 'ys_mutant_setup'
    AfterEach 'ys_mutant_teardown'

    Describe 'When: the env of step verify-and-add-path is read from the copy'
      Describe 'Then: [T-01-02] - wrong or missing wiring is detected'
        It '[Error] T-SR-VAESR-07: REF を checkout-info の sha に変えたコピーではその値が読める'
          _mut=$(_vae_mutant_set_env REF "\${{ steps.checkout-info.outputs.sha }}")
          When call _vae_env REF "$_VAE_STEP" "$_mut"
          The status should be success
          The output should equal "\${{ steps.checkout-info.outputs.sha }}"
        End

        It '[Error] T-SR-VAESR-08: SKIP_REPO を消したコピーでは SKIP_REPO が空で読める'
          _mut=$(_vae_mutant_del_env SKIP_REPO)
          When call _vae_env SKIP_REPO "$_VAE_STEP" "$_mut"
          The status should be success
          The output should be blank
        End
      End
    End
  End

  ##
  # A temp copy of action.yml with the runs section indented by two more
  # spaces; the readers take their columns from the first step item.
  Describe 'Given: a temporary copy of action.yml with the runs section re-indented'
    BeforeEach 'ys_mutant_setup'
    AfterEach 'ys_mutant_teardown'

    Describe 'When: the env of step verify-and-add-path is read from the copy'
      Describe 'Then: [T-01-03] - the reader does not depend on fixed indentation'
        # shellcheck disable=SC2016
        It '[Edge] T-SR-VAESR-09: 再インデントしたコピーでも REF は ${{ inputs.ref }} と読める'
          _mut=$(ys_mutant_reindent "$_VAE_YML")
          When call _vae_env REF "$_VAE_STEP" "$_mut"
          The status should be success
          The output should equal "\${{ inputs.ref }}"
        End
      End
    End
  End
End
