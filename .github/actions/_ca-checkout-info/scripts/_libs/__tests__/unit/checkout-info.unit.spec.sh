#!/usr/bin/env bash
# src: .github/actions/_ca-checkout-info/scripts/_libs/__tests__/unit/checkout-info.unit.spec.sh
# @(#) : unit tests for checkout-info.lib.sh
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash
# shellcheck disable=SC2034,SC2154

# Test suite for checkout-info.lib.sh
# Module: composite-action/checkout-info (test_scope CI)
# Target: _ca-checkout-info/scripts/_libs/checkout-info.lib.sh

# --- テスト基盤 ---
# (ShellSpec DSL: Describe / Context / It / When / The)

# --- テスト基盤 (git fixture) ---
Include "${SHELLSPEC_PROJECT_ROOT}/.github/actions/_ca-resolve-sha/scripts/__tests__/helpers/git-fixture.sh"

# --- テスト対象 ---
Include "${SHELLSPEC_PROJECT_ROOT}/.github/actions/_ca-checkout-info/scripts/_libs/checkout-info.lib.sh"

# --- 内部ヘルパー ---
# 定数
# 39-character owner (the upper bound accepted by validate_repo); used by T-CI-RRN-03
_RRN_OWNER_39="aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"

# --- テスト本体 ---

##
# checkout-info.lib.sh: helper functions for the _ca-checkout-info composite action.
# Assigned test IDs: T-CI-RRN-01 .. T-CI-RRN-06, T-CI-RFD-01 .. T-CI-RFD-11,
#                    T-CI-RHS-01 .. T-CI-RHS-07, T-CI-EOCI-01 .. T-CI-EOCI-09
Describe 'checkout-info.lib.sh'
  ##
  # resolve_repo_name: print the owner/repo string unchanged after checking it
  # with validate_repo.
  # Scenarios: a valid owner/repo is printed unchanged and returns 0;
  #            a value rejected by validate_repo is not printed
  #            (no slash, an empty value, an extra segment);
  #            the 39-character owner boundary is accepted;
  #            hyphen/dot names (my-org/my.repo-1) are accepted unchanged.
  Describe 'T-CI-RRN: resolve_repo_name'
    Describe 'Given: a repo string'
      # 正常系: a valid owner/repo is printed unchanged
      Context 'When: 正常系'
        It '[Normal] T-CI-RRN-01: owner/repo はそのまま出力し 0 を返す'
          When call resolve_repo_name "aglabo/ci-platform"
          The status should equal 0
          The stdout should equal "aglabo/ci-platform"
        End
      End

      # 異常系: a value rejected by validate_repo is not printed
      Context 'When: 異常系'
        It '[Error] T-CI-RRN-02: スラッシュのない値は出力せず非 0 を返す'
          When call resolve_repo_name "aglabo"
          The status should not equal 0
          The stdout should equal ""
          The stderr should include "::error::repo: invalid value 'aglabo'"
        End

        It '[Error] T-CI-RRN-04: 空文字列は出力せず非 0 を返す'
          When call resolve_repo_name ""
          The status should not equal 0
          The stdout should equal ""
          The stderr should include "::error::repo: value must not be empty"
        End

        It '[Error] T-CI-RRN-05: 余分なセグメントを含む値は出力せず非 0 を返す'
          When call resolve_repo_name "aglabo/ci-platform/extra"
          The status should not equal 0
          The stdout should equal ""
          The stderr should include "::error::repo: invalid value 'aglabo/ci-platform/extra'"
        End
      End

      # 境界値: owner length boundary accepted by validate_repo
      Context 'When: 境界値'
        It '[Edge] T-CI-RRN-03: 39 文字の owner はそのまま出力し 0 を返す'
          When call resolve_repo_name "${_RRN_OWNER_39}/ci-platform"
          The status should equal 0
          The stdout should equal "${_RRN_OWNER_39}/ci-platform"
        End

        It '[Edge] T-CI-RRN-06: ハイフン・ドットを含む owner/repo はそのまま出力し 0 を返す'
          When call resolve_repo_name "my-org/my.repo-1"
          The status should equal 0
          The stdout should equal "my-org/my.repo-1"
          The stderr should equal ""
        End
      End
    End
  End

  ##
  # resolve_first_dir: print the first directory name of a checkout path,
  # counted from the checkout root.
  # Scenarios: a one-directory checkout path prints that name and returns 0;
  #            a nested path prints its first component, not the last;
  #            an empty path, "." and "./" print nothing and return non-zero
  #            with an ::error:: line;
  #            backslash separators (.\tools\ci-platform, ./tools\ci-platform)
  #            are read as "/"; a trailing slash (one or two) is ignored; a path
  #            without a leading ./ (tool, a/b/c/tool) is used as it is.
  Describe 'T-CI-RFD: resolve_first_dir'
    Describe 'Given: a checkout path'
      # 正常系: the first directory name is printed
      Context 'When: 正常系'
        It '[Normal] T-CI-RFD-01: ./security-configs は security-configs を出力し 0 を返す'
          When call resolve_first_dir "./security-configs"
          The status should equal 0
          The stdout should equal "security-configs"
        End

        # 最初の要素を返す (最後の要素ではない)
        It '[Normal] T-CI-RFD-02: ./deps/alias-name は deps を出力し 0 を返す'
          When call resolve_first_dir "./deps/alias-name"
          The status should equal 0
          The stdout should equal "deps"
        End
      End

      # 異常系: no directory name remains; nothing is printed
      Context 'When: 異常系'
        It '[Error] T-CI-RFD-03: 空文字列は出力せず非 0 を返す'
          When call resolve_first_dir ""
          The status should not equal 0
          The stdout should equal ""
          The stderr should include "::error::checkout path: value must not be empty"
        End

        It '[Error] T-CI-RFD-04: . は出力せず非 0 を返す'
          When call resolve_first_dir "."
          The status should not equal 0
          The stdout should equal ""
          The stderr should include "::error::checkout path: has no directory name (got: '.')"
        End

        It '[Error] T-CI-RFD-05: ./ は出力せず非 0 を返す'
          When call resolve_first_dir "./"
          The status should not equal 0
          The stdout should equal ""
          The stderr should include "::error::checkout path: has no directory name (got: './')"
        End
      End

      # 境界値: backslash separators, trailing slashes, a path without a leading ./
      # (バックスラッシュの入力は単引用符で渡し、関数が 1 個のバックスラッシュを受け取るようにする)
      Context 'When: 境界値'
        It '[Edge] T-CI-RFD-06: .\tools\ci-platform は tools を出力し 0 を返す'
          When call resolve_first_dir '.\tools\ci-platform'
          The status should equal 0
          The stdout should equal "tools"
        End

        It '[Edge] T-CI-RFD-07: ./tools\ci-platform は tools を出力し 0 を返す'
          When call resolve_first_dir './tools\ci-platform'
          The status should equal 0
          The stdout should equal "tools"
        End

        It '[Edge] T-CI-RFD-08: ./tools/ci-platform/ は tools を出力し 0 を返す'
          When call resolve_first_dir './tools/ci-platform/'
          The status should equal 0
          The stdout should equal "tools"
        End

        It '[Edge] T-CI-RFD-09: tools/ci-platform// は tools を出力し 0 を返す'
          When call resolve_first_dir 'tools/ci-platform//'
          The status should equal 0
          The stdout should equal "tools"
        End

        It '[Edge] T-CI-RFD-10: tool は tool を出力し 0 を返す'
          When call resolve_first_dir 'tool'
          The status should equal 0
          The stdout should equal "tool"
        End

        It '[Edge] T-CI-RFD-11: a/b/c/tool は a を出力し 0 を返す'
          When call resolve_first_dir 'a/b/c/tool'
          The status should equal 0
          The stdout should equal "a"
        End
      End
    End
  End

  ##
  # resolve_head_sha: print the 40-digit HEAD SHA of a checkout path.
  # Scenarios: a valid git checkout prints its HEAD SHA and returns 0;
  #            a path that is not a git checkout (a non-git directory, a missing
  #            path, an empty path) prints nothing and returns non-zero with an
  #            ::error:: line;
  #            a git result that is not 40 hex digits (40 non-hex characters,
  #            39 digits, 41 digits) prints nothing and returns non-zero with
  #            an ::error:: line.
  Describe 'T-CI-RHS: resolve_head_sha'
    BeforeEach 'gf_setup'
    AfterEach 'gf_cleanup'

    Describe 'Given: a git checkout path'
      # 正常系: the 40-digit HEAD SHA is printed
      Context 'When: 正常系'
        # コミット 1 つの一時リポジトリ (ホストの git 設定から隔離)
        _rhs_head_of_one_commit_repo() {
          local _repo _sha
          _repo="$(gf_linear_repo repo 1)" || return 1
          _sha="$(gf_git "$_repo" rev-parse HEAD)" || return 1
          [[ "$_sha" =~ ^[0-9a-f]{40}$ ]] || return 1
          RHS_REPO="$_repo"
          RHS_EXPECTED_SHA="$_sha"
        }
        BeforeEach '_rhs_head_of_one_commit_repo'

        It '[Normal] T-CI-RHS-01: コミット 1 つのリポジトリは 40 桁の HEAD SHA を出力し 0 を返す'
          When call resolve_head_sha "$RHS_REPO"
          The status should equal 0
          The stdout should equal "$RHS_EXPECTED_SHA"
        End
      End

      # 異常系: not a git checkout; nothing is printed
      # (gf_run_in でホストの git 設定から隔離して実行する)
      Context 'When: 異常系'
        _rhs_non_git_dir() { RHS_DIR="$(gf_non_git_dir plain)"; }

        Context 'a directory that is not a git repository'
          BeforeEach '_rhs_non_git_dir'

          It '[Error] T-CI-RHS-02: git リポジトリでないディレクトリは出力せず非 0 を返す'
            When call gf_run_in "$RHS_DIR" resolve_head_sha "$RHS_DIR"
            The status should not equal 0
            The stdout should equal ""
            The stderr should include "::error::checkout path: not a git checkout"
          End
        End

        # git の出力が 40 桁の 16 進数でない場合 (git を関数で差し替える。各 Case の後に unset -f git)
        _rhs_stub_git() {
          RHS_STUB_VALUE="$1"
          git() { printf '%s\n' "$RHS_STUB_VALUE"; }
        }

        Context 'git rev-parse HEAD prints 40 characters that are not hex'
          BeforeEach '_rhs_stub_git zzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzz'
          AfterEach 'unset -f git'

          It '[Error] T-CI-RHS-05: 16 進数でない 40 文字は出力せず非 0 を返す'
            When call resolve_head_sha "${GF_TMP_ROOT}"
            The status should not equal 0
            The stdout should equal ""
            The stderr should include "::error::checkout path: not a 40-digit hex SHA (got: 'zzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzz')"
          End
        End

        Context 'git rev-parse HEAD prints 39 hex digits'
          BeforeEach '_rhs_stub_git aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa'
          AfterEach 'unset -f git'

          It '[Error] T-CI-RHS-06: 39 桁の 16 進数は出力せず非 0 を返す'
            When call resolve_head_sha "${GF_TMP_ROOT}"
            The status should not equal 0
            The stdout should equal ""
            The stderr should include "::error::checkout path: not a 40-digit hex SHA (got: 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa')"
          End
        End

        Context 'git rev-parse HEAD prints 41 hex digits'
          BeforeEach '_rhs_stub_git aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa'
          AfterEach 'unset -f git'

          It '[Error] T-CI-RHS-07: 41 桁の 16 進数は出力せず非 0 を返す'
            When call resolve_head_sha "${GF_TMP_ROOT}"
            The status should not equal 0
            The stdout should equal ""
            The stderr should include "::error::checkout path: not a 40-digit hex SHA (got: 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa')"
          End
        End

        Context 'a path that does not exist'
          BeforeEach '_rhs_non_git_dir'

          It '[Error] T-CI-RHS-03: 存在しないパスは出力せず非 0 を返す'
            When call gf_run_in "$RHS_DIR" resolve_head_sha "${GF_TMP_ROOT}/no-such-dir"
            The status should not equal 0
            The stdout should equal ""
            The stderr should include "::error::checkout path: not a git checkout"
          End
        End

        # 空パスは git -C "" がカレントのリポジトリを読むため、コミット 1 つのリポジトリを cwd にする
        Context 'an empty path with a repository as the working directory'
          _rhs_one_commit_cwd() { RHS_DIR="$(gf_linear_repo cwd-repo 1)"; }
          BeforeEach '_rhs_one_commit_cwd'

          It '[Error] T-CI-RHS-04: 空パスは出力せず非 0 を返す'
            When call gf_run_in "$RHS_DIR" resolve_head_sha ""
            The status should not equal 0
            The stdout should equal ""
            The stderr should include "::error::checkout path: value must not be empty"
          End
        End
      End
    End
  End

  ##
  # emit_outputs: append repo_name, dir_name and sha to the step output file
  # with write_output.
  # Scenarios: a usable output file receives the three lines in order and
  #            returns 0;
  #            an empty path or a path whose parent directory is missing writes
  #            nothing and returns non-zero with an ::error:: line;
  #            a repo name, dir name or sha containing CR or LF writes nothing
  #            (no partial output) and returns non-zero with an ::error:: line.
  Describe 'T-CI-EOCI: emit_outputs'
    BeforeEach 'gf_setup'
    AfterEach 'gf_cleanup'

    Describe 'Given: an empty output file'
      # 正常系: the three step outputs are written in order
      Context 'When: 正常系'
        # 空の出力ファイルを一時ルート配下に作成し、emit_outputs を実行して内容を出力する
        _eo_emit_and_dump() {
          local _file="${GF_TMP_ROOT}/github_output"
          : >"$_file" || return 1
          emit_outputs "$_file" "$@" || return 1
          cat -- "$_file"
        }

        It '[Normal] T-CI-EOCI-01: repo_name / dir_name / sha の 3 行を順に書き込み 0 を返す'
          When call _eo_emit_and_dump "aglabo/ci-platform" "security-configs" "0123456789abcdef0123456789abcdef01234567"
          The status should equal 0
          The lines of stdout should equal 3
          The line 1 of stdout should equal "repo_name=aglabo/ci-platform"
          The line 2 of stdout should equal "dir_name=security-configs"
          The line 3 of stdout should equal "sha=0123456789abcdef0123456789abcdef01234567"
        End
      End
    End

    Describe 'Given: an unusable output file or a value with CR/LF'
      # 異常系用ヘルパー: emit_outputs を実行し、cwd と一時ルートの一覧および出力ファイルの内容が
      # 実行前後で変わった場合のみその内容を stdout に出す (何も書かれなければ stdout は空)。
      # 戻り値は emit_outputs の終了コード。
      _eo_snapshot() {
        ls -A -- . "${GF_TMP_ROOT}"
        [ ! -f "${GF_TMP_ROOT}/github_output" ] || cat -- "${GF_TMP_ROOT}/github_output"
      }
      _eo_emit_error() {
        local _before _after _rc
        _before="$(_eo_snapshot)"
        emit_outputs "$@"
        _rc=$?
        _after="$(_eo_snapshot)"
        [ "$_before" = "$_after" ] || printf 'changed:\n%s\n' "$_after"
        return "$_rc"
      }
      # 空の出力ファイルを一時ルート配下に作成してから _eo_emit_error を実行する
      _eo_emit_error_to_empty_file() {
        : >"${GF_TMP_ROOT}/github_output" || return 1
        _eo_emit_error "${GF_TMP_ROOT}/github_output" "$@"
      }

      # 異常系: nothing is written and an ::error:: line is reported
      Context 'When: 異常系'
        It '[Error] T-CI-EOCI-02: 空のパスは何も書かず非 0 を返す'
          When call _eo_emit_error "" "aglabo/ci-platform" "security-configs" "0123456789abcdef0123456789abcdef01234567"
          The status should not equal 0
          The stdout should equal ""
          The stderr should include "::error::GITHUB_OUTPUT: is not a writable file"
        End

        It '[Error] T-CI-EOCI-03: 親ディレクトリのないパスは何も作らず非 0 を返す'
          When call _eo_emit_error "${GF_TMP_ROOT}/no-such-dir/github_output" "aglabo/ci-platform" "security-configs" "0123456789abcdef0123456789abcdef01234567"
          The status should not equal 0
          The stdout should equal ""
          The stderr should include "::error::GITHUB_OUTPUT: is not a writable file"
        End

        It '[Error] T-CI-EOCI-04: 改行を含む repo 名は何も書かず非 0 を返す'
          When call _eo_emit_error_to_empty_file $'x\nevil=1' "security-configs" "0123456789abcdef0123456789abcdef01234567"
          The status should not equal 0
          The stdout should equal ""
          The stderr should include "::error::repo_name: must not contain CR or LF"
        End

        It '[Error] T-CI-EOCI-05: 復帰文字を含む dir 名は何も書かず非 0 を返す'
          When call _eo_emit_error_to_empty_file "aglabo/ci-platform" $'d\rx' "0123456789abcdef0123456789abcdef01234567"
          The status should not equal 0
          The stdout should equal ""
          The stderr should include "::error::dir_name: must not contain CR or LF"
        End

        # sha が最後に書かれる値でも、先の 2 値を書く前に検査される (部分出力なし)
        It '[Error] T-CI-EOCI-06: 改行を含む sha は何も書かず非 0 を返す'
          When call _eo_emit_error_to_empty_file "aglabo/ci-platform" "security-configs" $'abc\nsha=forged'
          The status should not equal 0
          The stdout should equal ""
          The stderr should include "::error::sha: must not contain CR or LF"
        End
      End

      # 検査後の書き込み失敗: write_output を差し替え、指定キーの書き込みだけ失敗させる。
      # 元の write_output は保存して必ず戻す (他の example に差し替えを漏らさない)。
      # 標準出力には、失敗までに書かれた出力ファイルの内容を出す。戻り値は emit_outputs の終了コード。
      _eo_emit_write_fail() {
        local _fail_key="$1" _orig _rc
        shift
        _orig="$(declare -f write_output)"
        eval "write_output() { [ \"\$2\" = \"${_fail_key}\" ] && return 2; printf '%s=%s\n' \"\$2\" \"\$3\" >>\"\$1\"; }"
        : >"${GF_TMP_ROOT}/github_output"
        emit_outputs "${GF_TMP_ROOT}/github_output" "$@"
        _rc=$?
        eval "$_orig"
        cat -- "${GF_TMP_ROOT}/github_output"
        return "$_rc"
      }

      # 異常系: a write that fails after validation is reported with the failing key and stops there
      Context 'When: 検査後の書き込み失敗'
        It '[Error] T-CI-EOCI-07: repo_name の書き込み失敗は ::error:: で報告し何も書かない'
          When call _eo_emit_write_fail repo_name "aglabo/ci-platform" "security-configs" "0123456789abcdef0123456789abcdef01234567"
          The status should not equal 0
          The stdout should equal ""
          The stderr should include "::error::repo_name: failed to write"
        End

        It '[Error] T-CI-EOCI-08: dir_name の書き込み失敗は ::error:: で報告し repo_name までを残す'
          When call _eo_emit_write_fail dir_name "aglabo/ci-platform" "security-configs" "0123456789abcdef0123456789abcdef01234567"
          The status should not equal 0
          The stdout should equal "repo_name=aglabo/ci-platform"
          The stderr should include "::error::dir_name: failed to write"
        End

        It '[Error] T-CI-EOCI-09: sha の書き込み失敗は ::error:: で報告し repo_name と dir_name を残す'
          When call _eo_emit_write_fail sha "aglabo/ci-platform" "security-configs" "0123456789abcdef0123456789abcdef01234567"
          The status should not equal 0
          The stdout should equal "repo_name=aglabo/ci-platform
dir_name=security-configs"
          The stderr should include "::error::sha: failed to write"
        End
      End
    End
  End
End
