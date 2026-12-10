#!/usr/bin/env bash
# src: .github/actions/ca-validate-environment/scripts/__tests__/validate-permissions/functional/validate-permissions.functional.spec.sh
# @(#) : functional tests for validate_permissions in validate-permissions.sh
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash
# shellcheck disable=SC2034,SC2329

Describe 'T-VEN-VPM: validate-permissions.sh - validate_permissions() Functional'
  SCRIPT_DIR="${SHELLSPEC_PROJECT_ROOT}/.github/actions/ca-validate-environment/scripts"
  SCRIPT_PATH="${SCRIPT_DIR}/validate-permissions.sh"

  # Source the script
  Include "$SCRIPT_PATH"

  BeforeEach 'setup_permissions_test'
  AfterEach 'cleanup_permissions_test'

  setup_permissions_test() {
    export GITHUB_TOKEN="ghp_test_token"
    export GITHUB_OUTPUT="/dev/null"
  }

  cleanup_permissions_test() {
    unset GITHUB_TOKEN GITHUB_OUTPUT
  }

  # ============================================================================
  # Invalid actions-type argument
  # ============================================================================

  Describe 'invalid actions-type argument'
    It '[Error] T-VEN-VPM-01: returns failure for unknown type'
      When call validate_permissions "invalid"
      The status should be failure
      The stderr should include "Invalid actions-type"
    End

    It '[Error] T-VEN-VPM-02: outputs ::error:: to stderr for unknown type'
      When call validate_permissions "invalid"
      The status should be failure
      The stderr should include "Invalid actions-type"
    End

    It '[Error] T-VEN-VPM-03: returns failure for "write" type'
      When call validate_permissions "write"
      The status should be failure
      The stderr should include "Invalid actions-type"
    End

    It '[Error] T-VEN-VPM-04: returns failure for "admin" type'
      When call validate_permissions "admin"
      The status should be failure
      The stderr should include "Invalid actions-type"
    End
  End

  # ============================================================================
  # "read" argument
  # ============================================================================

  Describe '"read" argument'
    It '[Normal] T-VEN-VPM-05: returns success'
      When call validate_permissions "read"
      The status should be success
      The output should include "=== Validating GitHub Permissions ==="
    End

    It '[Normal] T-VEN-VPM-06: outputs contents: read message'
      When call validate_permissions "read"
      The output should include "contents: read is a required permission"
    End

    It '[Normal] T-VEN-VPM-07: does not call probe_github_write_permission'
      mock_called=0
      probe_github_write_permission() { mock_called=1; return 0; }
      export -f probe_github_write_permission
      When call validate_permissions "read"
      The status should be success
      The output should include "=== Validating GitHub Permissions ==="
    End
  End

  # ============================================================================
  # "commit" argument
  # ============================================================================

  Describe '"commit" argument'
    Context 'probe succeeds'
      BeforeEach 'mock_probe_success'

      mock_probe_success() {
        probe_github_write_permission() { return 0; }
        export -f probe_github_write_permission
      }

      It '[Normal] T-VEN-VPM-08: returns success'
        When call validate_permissions "commit"
        The status should be success
        The output should include "=== Validating GitHub Permissions ==="
      End

      It '[Normal] T-VEN-VPM-09: outputs commit validated message'
        When call validate_permissions "commit"
        The output should include "Commit operations permissions validated"
      End
    End

    Context 'probe fails'
      BeforeEach 'mock_probe_failure'

      mock_probe_failure() {
        probe_github_write_permission() { return 1; }
        export -f probe_github_write_permission
      }

      It '[Error] T-VEN-VPM-10: returns failure'
        When call validate_permissions "commit"
        The status should be failure
        The output should include "Checking GITHUB_TOKEN"
        The stderr should include "contents: write permission not granted"
      End

      It '[Error] T-VEN-VPM-11: outputs ::error:: to stderr'
        When call validate_permissions "commit"
        The status should be failure
        The stderr should include "contents: write permission not granted"
        The output should include "Checking GITHUB_TOKEN"
      End
    End
  End

  # ============================================================================
  # "pr" argument
  # ============================================================================

  Describe '"pr" argument'
    Context 'probe succeeds'
      BeforeEach 'mock_probe_success'

      mock_probe_success() {
        probe_github_write_permission() { return 0; }
        export -f probe_github_write_permission
      }

      It '[Normal] T-VEN-VPM-12: returns success'
        When call validate_permissions "pr"
        The status should be success
        The output should include "=== Validating GitHub Permissions ==="
      End

      It '[Normal] T-VEN-VPM-13: outputs PR validated message'
        When call validate_permissions "pr"
        The output should include "PR operations permissions validated"
      End
    End

    Context 'probe fails'
      BeforeEach 'mock_probe_failure'

      mock_probe_failure() {
        probe_github_write_permission() { return 1; }
        export -f probe_github_write_permission
      }

      It '[Error] T-VEN-VPM-14: returns failure'
        When call validate_permissions "pr"
        The status should be failure
        The output should include "Checking GITHUB_TOKEN"
        The stderr should include "pull-requests: write permission not granted"
      End

      It '[Error] T-VEN-VPM-15: outputs ::error:: to stderr'
        When call validate_permissions "pr"
        The status should be failure
        The stderr should include "pull-requests: write permission not granted"
        The output should include "Checking GITHUB_TOKEN"
      End
    End
  End

  # ============================================================================
  # GITHUB_TOKEN missing (common to all types)
  # ============================================================================

  Describe 'GITHUB_TOKEN not set'
    BeforeEach 'unset_github_token'

    unset_github_token() {
      unset GITHUB_TOKEN
    }

    It '[Error] T-VEN-VPM-16: returns failure for "read" type'
      When call validate_permissions "read"
      The status should be failure
      The output should include "Checking GITHUB_TOKEN"
      The stderr should include "GITHUB_TOKEN"
    End

    It '[Error] T-VEN-VPM-17: returns failure for "commit" type'
      When call validate_permissions "commit"
      The status should be failure
      The output should include "Checking GITHUB_TOKEN"
      The stderr should include "GITHUB_TOKEN"
    End

    It '[Error] T-VEN-VPM-18: returns failure for "pr" type'
      When call validate_permissions "pr"
      The status should be failure
      The output should include "Checking GITHUB_TOKEN"
      The stderr should include "GITHUB_TOKEN"
    End

    It '[Error] T-VEN-VPM-19: outputs ::error:: to stderr'
      When call validate_permissions "read"
      The status should be failure
      The stderr should include "GITHUB_TOKEN"
      The output should include "Checking GITHUB_TOKEN"
    End
  End

End
