#!/usr/bin/env bash
# shellcheck shell=bash
# src: ./.github/actions/ca-validate-environment/scripts/__tests__/validate-apps/unit/check-jq.unit.spec.sh
# @(#) : Unit tests for check_jq() in validate-apps.sh

Describe 'T-VEN-CJQ: check_jq()'
  SCRIPT_DIR="${SHELLSPEC_PROJECT_ROOT}/.github/actions/ca-validate-environment/scripts"
  Include "${SCRIPT_DIR}/validate-apps.sh"
  export GITHUB_OUTPUT="/dev/null"

  Context 'when jq is available'
    It '[Normal] T-VEN-CJQ-01: returns success'
      When call check_jq
      The status should be success
    End

    It '[Normal] T-VEN-CJQ-02: outputs nothing to stderr'
      When call check_jq
      The status should be success
      The stderr should be blank
    End
  End

  Context 'when jq is not available'
    setup_empty_path() {
      RM_CMD=$(command -v rm)
      EMPTY_DIR=$(mktemp -d)
      SAVED_PATH="$PATH"
      PATH="$EMPTY_DIR"
    }
    teardown_empty_path() {
      PATH="$SAVED_PATH"
      "$RM_CMD" -rf "$EMPTY_DIR"
    }
    BeforeEach 'setup_empty_path'
    AfterEach 'teardown_empty_path'

    It '[Error] T-VEN-CJQ-03: returns failure'
      When call check_jq
      The status should be failure
    End

    It '[Error] T-VEN-CJQ-04: outputs nothing to stderr'
      When call check_jq
      The status should be failure
      The stderr should be blank
    End
  End
End
