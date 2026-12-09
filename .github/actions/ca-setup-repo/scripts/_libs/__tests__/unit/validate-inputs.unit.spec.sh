#!/usr/bin/env bash
# src: .github/actions/ca-setup-repo/scripts/__tests__/unit/validate-inputs.unit.spec.sh
# @(#) : ShellSpec unit tests for validate-inputs.lib.sh
# shellcheck shell=bash

Include "${SHELLSPEC_PROJECT_ROOT}/.github/actions/ca-setup-repo/scripts/_libs/validate-inputs.lib.sh"

# ─── Tests

Describe 'T-SR-VIN: validate_inputs'
  Describe 'Given: valid inputs are provided'
    Describe 'When: validate_inputs is called with owner/repo, ./tools/agla, v1.0.0'
      Describe 'Then: [T-01-01] - valid inputs are accepted'
        It "[Normal] T-SR-VIN-01: exits 0"
          When call validate_inputs "owner/repo" "./tools/agla" "v1.0.0"
          The status should equal 0
        End
      End
    End
  End

  Describe 'Given: repo has no slash (invalid format)'
    Describe 'When: validate_inputs is called with an invalid repo'
      Describe 'Then: [T-01-02] - invalid repo is rejected'
        It "[Error] T-SR-VIN-02: repo without slash → stderr ::error:: and exits 1"
          When run validate_inputs "agla-doc-tools" "./tools/agla" "v1.0.0"
          The stderr should include "::error::"
          The status should equal 1
        End

        It "[Error] T-SR-VIN-03: repo with multiple slashes → stderr ::error:: and exits 1"
          When run validate_inputs "owner/repo/extra" "./tools/agla" "v1.0.0"
          The stderr should include "::error::"
          The status should equal 1
        End
      End
    End
  End

  Describe 'Given: path does not start with "./"'
    Describe 'When: validate_inputs is called with an invalid path prefix'
      Describe 'Then: [T-01-03] - invalid path is rejected'
        It "[Error] T-SR-VIN-04: relative path without ./ → stderr ::error:: and exits 1"
          When run validate_inputs "owner/repo" "tools/agla" "v1.0.0"
          The stderr should include "::error::"
          The status should equal 1
        End

        It "[Error] T-SR-VIN-05: absolute path → stderr ::error:: and exits 1"
          When run validate_inputs "owner/repo" "/tmp/tools" "v1.0.0"
          The stderr should include "::error::"
          The status should equal 1
        End
      End
    End
  End

  Describe 'Given: path contains ".." segment'
    Describe 'When: validate_inputs is called with path="./foo/../bar"'
      Describe 'Then: path traversal is rejected (same task as the group above)'
        It "[Error] T-SR-VIN-06: path with .. traversal → stderr ::error:: and exits 1"
          When run validate_inputs "owner/repo" "./foo/../bar" "v1.0.0"
          The stderr should include "::error::"
          The status should equal 1
        End
      End
    End
  End

  Describe 'Given: ref is empty string'
    Describe 'When: validate_inputs is called with ref=""'
      Describe 'Then: [T-01-04] - empty ref is rejected'
        It "[Error] T-SR-VIN-07: stderr contains ::error:: and exits 1"
          When run validate_inputs "owner/repo" "./tools/agla" ""
          The stderr should include "::error::"
          The status should equal 1
        End
      End
    End
  End

  Describe 'Given: ref is whitespace-only string'
    Describe 'When: validate_inputs is called with ref="  "'
      Describe 'Then: whitespace-only ref is rejected (same task as the group above)'
        It "[Error] T-SR-VIN-08: stderr contains ::error:: and exits 1"
          When run validate_inputs "owner/repo" "./tools/agla" "  "
          The stderr should include "::error::"
          The status should equal 1
        End
      End
    End
  End

  Describe 'Given: path contains ".." within a segment (not a traversal)'
    Describe 'When: validate_inputs is called with path="./foo..bar"'
      Describe 'Then: [T-01-05] - segment-internal ".." is accepted'
        It "[Edge] T-SR-VIN-09: exits 0 (no path traversal)"
          When call validate_inputs "owner/repo" "./foo..bar" "v1.0.0"
          The status should equal 0
        End
      End
    End
  End

  Describe 'Given: path="../outside" (starts with .. not ./)'
    Describe 'When: validate_inputs is called with path="../outside"'
      Describe 'Then: path not starting with ./ is rejected (same task as the group above)'
        It "[Edge] T-SR-VIN-10: path='../outside' は exit 1 になる"
          When run validate_inputs "owner/repo" "../outside" "v1.0.0"
          The stderr should include "::error::"
          The status should equal 1
        End
      End
    End
  End
End
