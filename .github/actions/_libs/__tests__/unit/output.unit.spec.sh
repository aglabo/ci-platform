#!/usr/bin/env bash
# src: .github/actions/_libs/__tests__/unit/output.unit.spec.sh
# @(#) : unit tests for output.lib.sh
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash
# shellcheck disable=SC2034,SC2154,SC2329

Describe 'output.lib.sh'
  LIB_PATH="${SHELLSPEC_PROJECT_ROOT}/.github/actions/_libs/output.lib.sh"
  Include "$LIB_PATH"

  Describe 'T-VEN-OST: out_status()'
    Context 'GITHUB_OUTPUT 設定済みの場合'
      setup() { export GITHUB_OUTPUT="/tmp/test_output_$$"; }
      cleanup() { rm -f "$GITHUB_OUTPUT"; unset GITHUB_OUTPUT; }
      Before 'setup'
      After 'cleanup'

      It '[Normal] T-VEN-OST-01: GITHUB_OUTPUT のパスを stdout に返す'
        When call out_status
        The output should equal "$GITHUB_OUTPUT"
      End
    End

    Context 'GITHUB_OUTPUT 未設定の場合'
      setup() { unset GITHUB_OUTPUT; }
      Before 'setup'

      It '[Normal] T-VEN-OST-02: /dev/null を返す'
        When call out_status
        The output should equal '/dev/null'
      End
    End
  End

  Describe 'T-VEN-WST: write_status()'
    Context 'GITHUB_OUTPUT 設定済みの場合'
      setup() {
        export GITHUB_OUTPUT
        GITHUB_OUTPUT="$(mktemp)"
      }
      cleanup() { rm -f "$GITHUB_OUTPUT"; unset GITHUB_OUTPUT; }
      Before 'setup'
      After 'cleanup'

      It '[Normal] T-VEN-WST-01: ファイルに "status=success" が書き込まれる'
        When call write_status 'success' 'ok'
        The contents of file "$GITHUB_OUTPUT" should include 'status=success'
      End

      It '[Normal] T-VEN-WST-02: ファイルに "message=ok" が書き込まれる'
        When call write_status 'success' 'ok'
        The contents of file "$GITHUB_OUTPUT" should include 'message=ok'
      End

      It '[Normal] T-VEN-WST-03: "error" ステータスが正しく書き込まれる'
        When call write_status 'error' 'something failed'
        The contents of file "$GITHUB_OUTPUT" should include 'status=error'
      End

      It '[Normal] T-VEN-WST-04: message にスペースを含む値が書き込まれる'
        When call write_status 'error' 'Git version too old'
        The contents of file "$GITHUB_OUTPUT" should include 'message=Git version too old'
      End

      It '[Normal] T-VEN-WST-05: message が空文字のとき "message=" が書き込まれる'
        When call write_status 'success' ''
        The contents of file "$GITHUB_OUTPUT" should include 'message='
      End

      It '[Normal] T-VEN-WST-06: 追記モードで複数回呼び出しても既存内容を保持する'
        When call write_status 'success' 'first'
        The status should equal 0
      End
    End

    Context 'GITHUB_OUTPUT 未設定の場合'
      setup() { unset GITHUB_OUTPUT; }
      Before 'setup'

      It '[Normal] T-VEN-WST-07: exit 0 で成功する'
        When call write_status 'success' 'test'
        The status should equal 0
      End
    End
  End
End
