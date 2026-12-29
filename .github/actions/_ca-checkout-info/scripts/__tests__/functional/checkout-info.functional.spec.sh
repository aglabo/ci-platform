#!/usr/bin/env bash
# src: .github/actions/_ca-checkout-info/scripts/__tests__/functional/checkout-info.functional.spec.sh
# @(#) : functional tests for checkout-info.sh
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash
# shellcheck disable=SC2034,SC2154

# Functional test suite for checkout-info.sh
# Module: composite-action/checkout-info (test_scope CI)
# Target: _ca-checkout-info/scripts/checkout-info.sh

# --- テスト基盤 ---
# (ShellSpec DSL: Describe / Context / It / When / The)

# --- テスト対象 ---
# Script under test; executed with bash (not Included) by _mainf_run
_MAINF_SCRIPT="${SHELLSPEC_PROJECT_ROOT}/.github/actions/_ca-checkout-info/scripts/checkout-info.sh"

# --- ヘルパー ---
# Real git repository fixtures (gf_setup / gf_cleanup / gf_linear_repo / ...)
Include "${SHELLSPEC_PROJECT_ROOT}/.github/actions/_ca-resolve-sha/scripts/__tests__/helpers/git-fixture.sh"

# --- 内部ヘルパー ---
# 定数

# Checkout path and repository name shared by every case
_MAINF_PATH="./security-configs"
_MAINF_REPO_NAME="aglabo/ci-platform"

# 関数

##
# Prepare the per-example environment: a temporary root (gf_setup), a working
# directory holding a 2-commit git repository at ./security-configs, an empty
# step output file, and the action inputs. Variables a case sets itself are
# unset first. A fixture step that fails after gf_setup removes the temporary
# root here, because ShellSpec skips AfterEach when BeforeEach fails.
# Sets: _MAINF_WORKDIR — the working directory (parent of ./security-configs);
#       _MAINF_CHECKOUT — the fixture repository path; _MAINF_OUTPUT — the output file.
# Exports: GITHUB_OUTPUT, INPUT_REPO, INPUT_PATH.
# @return 0 on success, 1 when any fixture step fails
_mainf_setup() {
  gf_setup || return 1
  _MAINF_WORKDIR="${GF_TMP_ROOT}/work"
  _MAINF_CHECKOUT="$(gf_linear_repo work/security-configs 2)" || {
    gf_cleanup
    return 1
  }
  _MAINF_OUTPUT="${GF_TMP_ROOT}/github-output"
  : >"$_MAINF_OUTPUT" || {
    gf_cleanup
    return 1
  }
  export GITHUB_OUTPUT="$_MAINF_OUTPUT"
  export INPUT_REPO="$_MAINF_REPO_NAME"
  export INPUT_PATH="$_MAINF_PATH"
}

##
# Run checkout-info.sh with the working directory as cwd (gf_run_in), so the
# host's global / system git config never changes its git queries.
# Requires: _mainf_setup has been called (BeforeEach).
# @stdout / @stderr the script's output
# @return the script's exit code, 99 when cd fails
_mainf_run() {
  gf_run_in "$_MAINF_WORKDIR" bash "$_MAINF_SCRIPT"
}

##
# Source checkout-info.sh in a subshell whose working directory is the working
# directory, then report whether main is defined; main must not run, so nothing
# is written to the output file. gf_run_in's subshell keeps the sourced
# definitions out of the spec shell.
# Requires: _mainf_setup has been called (BeforeEach).
# @stdout "main-defined" when main is a function after sourcing
# @stderr anything printed while sourcing
# @return 0 when sourcing succeeds and main is defined, non-zero otherwise
_mainf_source() {
  gf_run_in "$_MAINF_WORKDIR" bash -c '. "$1" && declare -F main' _ "$_MAINF_SCRIPT"
}

##
# Source checkout-info.sh by the bare relative path ./checkout-info.sh from the
# script directory, then print a marker. If the guard failed, main would run
# (INPUT_PATH does not exist there) and exit the shell, so the marker would
# never print and the status would be non-zero.
# Requires: _mainf_setup has been called (BeforeEach).
# @stdout "sourced" when sourcing returned to the caller
# @return 0 when sourcing returns, non-zero otherwise
_mainf_source_relative() {
  gf_run_in "$(dirname "$_MAINF_SCRIPT")" bash -c '. ./checkout-info.sh && echo sourced'
}

##
# Source checkout-info.sh by absolute path with whatever inputs the case set,
# then print a marker. If the guard failed, main would run, fail on the invalid
# inputs and exit the shell, so the marker would never print.
# Requires: _mainf_setup has been called (BeforeEach).
# @stdout "sourced" when sourcing returned to the caller
# @return 0 when sourcing returns, non-zero otherwise
_mainf_source_marker() {
  gf_run_in "$_MAINF_WORKDIR" bash -c '. "$1" && echo sourced' _ "$_MAINF_SCRIPT"
}

# --- テスト本体 ---

##
# checkout-info.sh: entry point of the _ca-checkout-info composite action; reads
# the environment and writes repo_name / dir_name / sha to GITHUB_OUTPUT.
# Assigned test IDs: T-CI-MAINCI-01 .. T-CI-MAINCI-19
Describe 'checkout-info.sh'
  BeforeEach '_mainf_setup'
  AfterEach 'gf_cleanup'

  Describe 'T-CI-MAINCI: main'
    Context 'Given: valid INPUT_REPO and INPUT_PATH of a git checkout'
      Context 'When: the script is executed'
        Context 'Then: [T-01-01] writes repo_name, dir_name and sha'
          It '[Normal] T-CI-MAINCI-01: 正常実行は終了コード 0'
            When call _mainf_run
            The status should equal 0
          End

          It '[Normal] T-CI-MAINCI-02: repo_name / dir_name / sha をこの順で出力する'
            _expected="repo_name=${_MAINF_REPO_NAME}
dir_name=security-configs
sha=$(gf_git "$_MAINF_CHECKOUT" rev-parse HEAD)"
            When call _mainf_run
            The status should equal 0
            The contents of file "$_MAINF_OUTPUT" should equal "$_expected"
          End
        End
      End
    End

    Context 'Given: INPUT_REPO without an owner part'
      Context 'When: the script is executed'
        Context 'Then: [T-01-02] fails and writes no output'
          It '[Error] T-CI-MAINCI-03: owner なしの INPUT_REPO は exit 1 で出力なし'
            export INPUT_REPO="ci-platform"
            When call _mainf_run
            The status should equal 1
            The stderr should start with "::error::"
            The lines of stderr should equal 1
            The contents of file "$_MAINF_OUTPUT" should equal ""
          End
        End
      End
    End

    Context 'Given: the script is sourced instead of executed'
      Context 'When: sourcing checkout-info.sh'
        Context 'Then: [T-01-03] runs nothing and defines main'
          It '[Edge] T-CI-MAINCI-04: source しても main は実行されず出力なし'
            When call _mainf_source
            The status should equal 0
            The stdout should equal "main"
            The contents of file "$_MAINF_OUTPUT" should equal ""
          End
        End
      End
    End

    Context 'Given: the repository is checked out under a different directory name'
      Context 'When: the script is executed'
        Context 'Then: [T-01-04] dir_name follows INPUT_PATH, repo_name follows INPUT_REPO'
          It '[Normal] T-CI-MAINCI-05: リポジトリ名と異なる配置ディレクトリでも dir_name は INPUT_PATH の先頭ディレクトリ名'
            export INPUT_REPO="aglabo/global-configs"
            _expected="repo_name=aglabo/global-configs
dir_name=security-configs
sha=$(gf_git "$_MAINF_CHECKOUT" rev-parse HEAD)"
            When call _mainf_run
            The status should equal 0
            The contents of file "$_MAINF_OUTPUT" should equal "$_expected"
          End
        End
      End
    End

    Context 'Given: an invalid INPUT_REPO rejected by validate_repo'
      Context 'When: the script is executed'
        Context 'Then: [T-01-05] fails fast with ::error:: and writes no output'
          It '[Error] T-CI-MAINCI-06: 空の INPUT_REPO は exit 1 で出力なし'
            export INPUT_REPO=""
            When call _mainf_run
            The status should equal 1
            The stderr should start with "::error::"
            The lines of stderr should equal 1
            The contents of file "$_MAINF_OUTPUT" should equal ""
          End

          It '[Error] T-CI-MAINCI-07: 余分なセグメントを持つ INPUT_REPO は exit 1 で出力なし'
            export INPUT_REPO="aglabo/ci-platform/extra"
            When call _mainf_run
            The status should equal 1
            The stderr should start with "::error::"
            The lines of stderr should equal 1
            The contents of file "$_MAINF_OUTPUT" should equal ""
          End
        End
      End
    End

    Context 'Given: INPUT_PATH that does not exist or is not a git repository'
      Context 'When: the script is executed'
        Context 'Then: [T-01-06] fails with ::error:: and writes no output'
          It '[Error] T-CI-MAINCI-08: 存在しない INPUT_PATH は exit 1 で出力なし'
            export INPUT_PATH="./no-such-dir"
            When call _mainf_run
            The status should equal 1
            The stderr should include "::error::"
            The stderr should include "checkout path: not a git checkout (got: './no-such-dir')"
            The contents of file "$_MAINF_OUTPUT" should equal ""
          End

          It '[Error] T-CI-MAINCI-09: git リポジトリでない既存ディレクトリの INPUT_PATH は exit 1 で出力なし'
            mkdir "${_MAINF_WORKDIR}/plain-dir"
            export INPUT_PATH="./plain-dir"
            When call _mainf_run
            The status should equal 1
            The stderr should include "::error::"
            The stderr should include "checkout path: not a git checkout (got: './plain-dir')"
            The contents of file "$_MAINF_OUTPUT" should equal ""
          End
        End
      End
    End

    Context 'Given: INPUT_REPO or INPUT_PATH that is unset or empty'
      Context 'When: the script is executed'
        Context 'Then: [T-01-07] fails with a single ::error:: line and writes no output'
          It '[Error] T-CI-MAINCI-10: INPUT_REPO が未設定なら exit 1 で出力なし'
            unset INPUT_REPO
            When call _mainf_run
            The status should equal 1
            The stderr should start with "::error::"
            The stderr should include "repo: value must not be empty"
            The lines of stderr should equal 1
            The contents of file "$_MAINF_OUTPUT" should equal ""
          End

          It '[Error] T-CI-MAINCI-11: 空の INPUT_PATH は exit 1 で出力なし'
            export INPUT_PATH=""
            When call _mainf_run
            The status should equal 1
            The stderr should start with "::error::"
            The stderr should include "checkout path: value must not be empty"
            The lines of stderr should equal 1
            The contents of file "$_MAINF_OUTPUT" should equal ""
          End

          It '[Error] T-CI-MAINCI-12: INPUT_PATH が未設定なら exit 1 で出力なし'
            unset INPUT_PATH
            When call _mainf_run
            The status should equal 1
            The stderr should start with "::error::"
            The stderr should include "checkout path: value must not be empty"
            The lines of stderr should equal 1
            The contents of file "$_MAINF_OUTPUT" should equal ""
          End
        End
      End
    End

    Context 'Given: valid inputs are set and the script is sourced by a bare relative path'
      Context 'When: sourcing ./checkout-info.sh from the script directory'
        Context 'Then: [T-01-08] returns 0 without running main or writing output'
          It '[Edge] T-CI-MAINCI-13: 相対パス ./checkout-info.sh の source は main を実行せず出力なし'
            When call _mainf_source_relative
            The status should equal 0
            The stdout should equal "sourced"
            The stderr should equal ""
            The contents of file "$_MAINF_OUTPUT" should equal ""
          End
        End
      End
    End

    Context 'Given: INPUT_PATH points to a directory that does not exist'
      Context 'When: sourcing checkout-info.sh'
        Context 'Then: [T-01-09] returns 0 without running main or writing output'
          It '[Normal] T-CI-MAINCI-14: 存在しない INPUT_PATH でも source は 0 を返し出力なし'
            export INPUT_PATH="./cfg"
            When call _mainf_source_marker
            The status should equal 0
            The stdout should equal "sourced"
            The stderr should equal ""
            The contents of file "$_MAINF_OUTPUT" should equal ""
          End
        End
      End
    End

    Context 'Given: INPUT_REPO is empty, so main would fail with ::error::'
      Context 'When: sourcing checkout-info.sh'
        Context 'Then: [T-01-10] does not run main and prints no error'
          It '[Normal] T-CI-MAINCI-15: 空の INPUT_REPO でも source は main を実行せず stderr なし'
            export INPUT_REPO=""
            When call _mainf_source_marker
            The status should equal 0
            The stdout should equal "sourced"
            The stderr should equal ""
            The contents of file "$_MAINF_OUTPUT" should equal ""
          End
        End
      End
    End

    Context 'Given: a multi-segment INPUT_PATH whose first directory differs from its basename'
      Context 'When: the script is executed'
        Context 'Then: [T-01-11] dir_name is the first directory name'
          It '[Edge] T-CI-MAINCI-16: 複数階層の INPUT_PATH は先頭ディレクトリ名を dir_name にする'
            _deps="$(gf_linear_repo work/deps/alias-name 2)"
            export INPUT_PATH="./deps/alias-name"
            _expected="repo_name=${_MAINF_REPO_NAME}
dir_name=deps
sha=$(gf_git "$_deps" rev-parse HEAD)"
            When call _mainf_run
            The status should equal 0
            The contents of file "$_MAINF_OUTPUT" should equal "$_expected"
          End
        End
      End
    End

    Context 'Given: GITHUB_OUTPUT that cannot be used'
      Context 'When: the script is executed'
        Context 'Then: [T-01-12] fails with a single ::error:: line'
          It '[Error] T-CI-MAINCI-17: GITHUB_OUTPUT が未設定なら exit 1'
            unset GITHUB_OUTPUT
            When call _mainf_run
            The status should equal 1
            The stderr should start with "::error::"
            The lines of stderr should equal 1
          End

          It '[Error] T-CI-MAINCI-18: 書き込めない GITHUB_OUTPUT (ディレクトリ) は exit 1'
            export GITHUB_OUTPUT="$_MAINF_WORKDIR"
            When call _mainf_run
            The status should equal 1
            The stderr should include "::error::"
          End
        End
      End
    End

    Context 'Given: INPUT_PATH is a valid git repository with no commits'
      Context 'When: the script is executed'
        Context 'Then: [T-01-13] fails with ::error:: and writes no output'
          It '[Error] T-CI-MAINCI-19: コミットのない git リポジトリの INPUT_PATH は exit 1 で出力なし'
            gf_init_repo work/empty-repo >/dev/null
            export INPUT_PATH="./empty-repo"
            When call _mainf_run
            The status should equal 1
            The stderr should include "::error::"
            The contents of file "$_MAINF_OUTPUT" should equal ""
          End
        End
      End
    End
  End
End
