#!/usr/bin/env bash
# shellcheck shell=bash
# src: ./.github/actions/ca-validate-environment/scripts/__tests__/validate-apps/functional/get-app-version.functional.spec.sh
# @(#) : Functional tests for get_app_version() in validate-apps.sh

Describe 'T-VEN-GAV: get_app_version()'
  SCRIPT_DIR="${SHELLSPEC_PROJECT_ROOT}/.github/actions/ca-validate-environment/scripts"
  Include "${SCRIPT_DIR}/validate-apps.sh"
  export GITHUB_OUTPUT="/dev/null"

  Context 'with existing command'
    It '[Normal] T-VEN-GAV-01: returns success for git'
      When call get_app_version "git"
      The status should be success
      The output should not be blank
    End

    It '[Normal] T-VEN-GAV-02: outputs non-empty version string'
      When call get_app_version "git"
      The status should be success
      The output should not be blank
    End
  End

  Context 'with non-existent command'
    It '[Error] T-VEN-GAV-03: returns failure'
      When call get_app_version "nonExistentCmd12345"
      The status should be failure
    End
  End

  Context 'with multi-line output command'
    setup_multiline_cmd() {
      TMPDIR_MULTILINE=$(mktemp -d)
      cat > "${TMPDIR_MULTILINE}/multiline-version" << 'SCRIPT'
#!/bin/sh
echo "line one version 1.2.3"
echo "line two extra info"
echo "line three more data"
SCRIPT
      chmod +x "${TMPDIR_MULTILINE}/multiline-version"
      PATH="${TMPDIR_MULTILINE}:${PATH}"
    }
    teardown_multiline_cmd() {
      rm -rf "$TMPDIR_MULTILINE"
    }
    BeforeEach 'setup_multiline_cmd'
    AfterEach 'teardown_multiline_cmd'

    It '[Normal] T-VEN-GAV-04: returns success'
      When call get_app_version "multiline-version"
      The status should be success
      The output should not be blank
    End

    It '[Normal] T-VEN-GAV-05: returns only first line'
      When call get_app_version "multiline-version"
      The status should be success
      The lines of output should equal 1
    End

    It '[Normal] T-VEN-GAV-06: returns first line content'
      When call get_app_version "multiline-version"
      The status should be success
      The output should include "line one version 1.2.3"
    End
  End

  Context 'with large multi-line output command'
    # Output far exceeds the pipe buffer, so a reader that stops after the first line
    # breaks the pipe. The large write is the last step so its failure is the exit status.
    setup_large_output_cmd() {
      TMPDIR_LARGE=$(mktemp -d)
      cat > "${TMPDIR_LARGE}/large-version" << 'SCRIPT'
#!/bin/sh
echo "line one version 1.2.3"
awk 'BEGIN { for (i = 0; i < 20000; i++) print "filler line to exceed the pipe buffer ..........." }'
SCRIPT
      chmod +x "${TMPDIR_LARGE}/large-version"
      PATH="${TMPDIR_LARGE}:${PATH}"
    }
    teardown_large_output_cmd() {
      rm -rf "$TMPDIR_LARGE"
    }
    BeforeEach 'setup_large_output_cmd'
    AfterEach 'teardown_large_output_cmd'

    It '[Normal] T-VEN-GAV-07: returns only first line for large output'
      When call get_app_version "large-version"
      The status should be success
      The output should equal "line one version 1.2.3"
    End
  End

  Context 'with command that prints and then fails'
    setup_failing_cmd() {
      TMPDIR_FAILING=$(mktemp -d)
      cat > "${TMPDIR_FAILING}/failing-version" << 'SCRIPT'
#!/bin/sh
echo "line one version 1.2.3"
exit 1
SCRIPT
      chmod +x "${TMPDIR_FAILING}/failing-version"
      PATH="${TMPDIR_FAILING}:${PATH}"
    }
    teardown_failing_cmd() {
      rm -rf "$TMPDIR_FAILING"
    }
    BeforeEach 'setup_failing_cmd'
    AfterEach 'teardown_failing_cmd'

    It '[Error] T-VEN-GAV-08: returns failure without output when command exits non-zero'
      When call get_app_version "failing-version"
      The status should be failure
      The output should be blank
    End
  End
End
