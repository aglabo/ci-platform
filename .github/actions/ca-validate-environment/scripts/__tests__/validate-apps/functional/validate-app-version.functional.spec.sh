#!/usr/bin/env bash
# shellcheck shell=bash
# src: ./.github/actions/ca-validate-environment/scripts/__tests__/validate-apps/functional/validate-app-version.functional.spec.sh
# @(#) : Functional tests for validate_app_version() in validate-apps.sh

Describe 'T-VEN-VAVF: validate_app_version()'
  # Get absolute path to script
  SCRIPT_DIR="${SHELLSPEC_PROJECT_ROOT}/.github/actions/ca-validate-environment/scripts"
  SCRIPT_PATH="${SCRIPT_DIR}/validate-apps.sh"

  # Mock GITHUB_OUTPUT
  export GITHUB_OUTPUT="/dev/null"

  # Source the script to load functions
  Include "$SCRIPT_PATH"

  Context 'success cases'
    It '[Normal] T-VEN-VAVF-01: returns SUCCESS for valid version (git)'
      When call validate_app_version "git" "Git" "field:3" "2.0"
      The status should be success
      The line 1 of output should start with "SUCCESS:"
      The stderr should include "✓"
    End

    It '[Normal] T-VEN-VAVF-02: returns SUCCESS when version meets minimum'
      When call validate_app_version "bash" "Bash" "regex:version ([0-9.]+)" "4.0"
      The status should be success
      The line 1 of output should start with "SUCCESS:"
      The stderr should include "✓"
    End

    It '[Normal] T-VEN-VAVF-03: returns WARNING when no minimum version specified'
      When call validate_app_version "git" "Git" "" ""
      The status should be success
      The line 1 of output should start with "WARNING:"
      The line 1 of output should include "version check skipped"
      The stderr should include "::warning::"
    End
  End

  Context 'version too low'
    It '[Error] T-VEN-VAVF-04: returns ERROR when version is below minimum'
      When call validate_app_version "git" "Git" "field:3" "999.0"
      The status should be failure
      The line 1 of output should start with "ERROR:"
      The line 1 of output should include "below minimum required"
      The stderr should include "::error::"
    End

    It '[Error] T-VEN-VAVF-05: returns ERROR with version details'
      When call validate_app_version "bash" "Bash" "regex:version ([0-9.]+)" "999.0"
      The status should be failure
      The line 1 of output should start with "ERROR:"
      The line 1 of output should include "999.0"
      The stderr should include "✓"
      The stderr should include "::error::"
    End
  End

  Context 'extraction errors'
    It '[Error] T-VEN-VAVF-06: returns ERROR when extractor is invalid'
      When call validate_app_version "git" "Git" "field:abc" "2.30"
      The status should be failure
      The line 1 of output should start with "ERROR:"
      The stderr should include "::error::"
      The stderr should include "Invalid field number"
    End

    It '[Error] T-VEN-VAVF-07: returns ERROR when regex pattern does not match'
      When call validate_app_version "git" "Git" "regex:notfound ([0-9.]+)" "2.30"
      The status should be failure
      The line 1 of output should start with "ERROR:"
      The stderr should include "::error::"
      The stderr should include "Pattern did not match"
    End
  End
End
