#!/usr/bin/env bash
# src: .github/actions/ca-validate-environment/scripts/__tests__/validate-git-runner/unit/validate-git-runner.architecture.unit.spec.sh
# @(#) : unit tests for the architecture checks of validate-git-runner.sh
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash

Describe 'validate-git-runner.sh - Architecture Unit'
  SCRIPT_DIR="${SHELLSPEC_PROJECT_ROOT}/.github/actions/ca-validate-environment/scripts"
  SCRIPT_PATH="${SCRIPT_DIR}/validate-git-runner.sh"

  # Source the script
  Include "$SCRIPT_PATH"

  # ============================================================================
  # OS Detection Tests
  # ============================================================================

  Describe 'T-VEN-DOS: detect_os()'
    Context 'with Linux argument'
      It '[Normal] T-VEN-DOS-01: returns normalized os name'
        When call detect_os "Linux"
        The status should be success
        The output should eq "linux"
      End
    End

    Context 'with Darwin argument'
      It '[Normal] T-VEN-DOS-02: returns normalized os name'
        When call detect_os "Darwin"
        The status should be success
        The output should eq "darwin"
      End
    End

    Context 'with uppercase LINUX argument'
      It '[Normal] T-VEN-DOS-03: normalizes to lowercase'
        When call detect_os "LINUX"
        The status should be success
        The output should eq "linux"
      End
    End

    Context 'with Windows MINGW64 string'
      It '[Normal] T-VEN-DOS-04: normalizes to lowercase'
        When call detect_os "MINGW64_NT-10.0-19045"
        The status should be success
        The output should eq "mingw64_nt-10.0-19045"
      End
    End

    Context 'with Cygwin string'
      It '[Normal] T-VEN-DOS-05: normalizes to lowercase'
        When call detect_os "CYGWIN_NT-10.0"
        The status should be success
        The output should eq "cygwin_nt-10.0"
      End
    End
  End

  # ============================================================================
  # Architecture Detection Tests
  # ============================================================================

  Describe 'T-VEN-DAR: detect_architecture()'
    Context 'with x86_64 argument'
      It '[Normal] T-VEN-DAR-01: returns x86_64'
        When call detect_architecture "x86_64"
        The status should be success
        The output should eq "x86_64"
      End
    End

    Context 'with aarch64 argument'
      It '[Normal] T-VEN-DAR-02: returns aarch64'
        When call detect_architecture "aarch64"
        The status should be success
        The output should eq "aarch64"
      End
    End

    Context 'with 32bit ARM argument'
      It '[Normal] T-VEN-DAR-03: returns arm'
        When call detect_architecture "arm"
        The status should be success
        The output should eq "arm"
      End
    End

    Context 'with 32bit x86 argument'
      It '[Normal] T-VEN-DAR-04: returns i686'
        When call detect_architecture "i686"
        The status should be success
        The output should eq "i686"
      End
    End
  End

  # ============================================================================
  # OS Validation Tests
  # ============================================================================

  Describe 'T-VEN-VOS: validate_os()'
    Context 'with Linux OS'
      It '[Normal] T-VEN-VOS-01: returns success for Linux OS'
        When call validate_os "linux"
        The status should be success
        The output should eq "SUCCESS:Operating system is Linux"
      End
    End

    Context 'with non-Linux OS'
      It '[Error] T-VEN-VOS-02: returns failure for Darwin (macOS)'
        When call validate_os "darwin"
        The status should be failure
        The output should eq "ERROR:Unsupported OS: darwin (Linux required)"
      End

      It '[Error] T-VEN-VOS-03: returns failure for Windows'
        When call validate_os "mingw64_nt-10.0-19045"
        The status should be failure
        The output should eq "ERROR:Unsupported OS: mingw64_nt-10.0-19045 (Linux required)"
      End

      It '[Error] T-VEN-VOS-04: returns failure for FreeBSD'
        When call validate_os "freebsd"
        The status should be failure
        The output should eq "ERROR:Unsupported OS: freebsd (Linux required)"
      End

      It '[Error] T-VEN-VOS-05: returns failure with empty OS value'
        When call validate_os ""
        The status should be failure
        The output should eq "ERROR:Unsupported OS:  (Linux required)"
      End
    End
  End
End
