#!/usr/bin/env bash
# src: .github/actions/ca-validate-environment/scripts/__tests__/validate-git-runner/functional/validate-git-runner.architecture.functional.spec.sh
# @(#) : functional tests for the architecture checks of validate-git-runner.sh
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash

Describe 'validate-git-runner.sh - Architecture Functional'
  SCRIPT_DIR="${SHELLSPEC_PROJECT_ROOT}/.github/actions/ca-validate-environment/scripts"
  SCRIPT_PATH="${SCRIPT_DIR}/validate-git-runner.sh"

  # Source the script
  Include "$SCRIPT_PATH"

  # ============================================================================
  # Architecture Normalization Tests
  # ============================================================================

  Describe 'T-VEN-NAR: normalize_architecture()'
    Context 'amd64 variants'
      It '[Normal] T-VEN-NAR-01: normalizes x86_64 to amd64'
        When call normalize_architecture "x86_64"
        The status should be success
        The output should eq "amd64"
      End

      It '[Normal] T-VEN-NAR-02: normalizes amd64 to amd64 (idempotent)'
        When call normalize_architecture "amd64"
        The status should be success
        The output should eq "amd64"
      End

      It '[Normal] T-VEN-NAR-03: normalizes x64 to amd64'
        When call normalize_architecture "x64"
        The status should be success
        The output should eq "amd64"
      End
    End

    Context 'arm64 variants'
      It '[Normal] T-VEN-NAR-04: normalizes aarch64 to arm64'
        When call normalize_architecture "aarch64"
        The status should be success
        The output should eq "arm64"
      End

      It '[Normal] T-VEN-NAR-05: normalizes arm64 to arm64 (idempotent)'
        When call normalize_architecture "arm64"
        The status should be success
        The output should eq "arm64"
      End
    End

    Context 'unsupported architectures'
      It '[Error] T-VEN-NAR-06: returns failure for mips'
        When call normalize_architecture "mips"
        The status should be failure
      End

      It '[Error] T-VEN-NAR-07: returns failure for riscv'
        When call normalize_architecture "riscv"
        The status should be failure
      End

      It '[Error] T-VEN-NAR-08: returns failure for empty string'
        When call normalize_architecture ""
        The status should be failure
      End

      It '[Error] T-VEN-NAR-09: returns failure for 32bit arm'
        When call normalize_architecture "arm"
        The status should be failure
      End

      It '[Error] T-VEN-NAR-10: returns failure for 32bit i686'
        When call normalize_architecture "i686"
        The status should be failure
      End

      It '[Error] T-VEN-NAR-11: returns failure for uppercase X86_64 (case-sensitive)'
        When call normalize_architecture "X86_64"
        The status should be failure
      End
    End
  End

  # ============================================================================
  # Architecture Validation Tests
  # ============================================================================

  Describe 'T-VEN-VEA: validate_expected_arch()'
    BeforeEach 'setup_expected_arch'
    AfterEach 'cleanup_expected_arch'

    setup_expected_arch() {
      EXPECTED_ARCH=""
    }

    cleanup_expected_arch() {
      unset EXPECTED_ARCH
    }

    Context 'valid expected architectures'
      It '[Normal] T-VEN-VEA-01: accepts amd64'
        EXPECTED_ARCH="amd64"
        When call validate_expected_arch
        The status should be success
      End

      It '[Normal] T-VEN-VEA-02: accepts arm64'
        EXPECTED_ARCH="arm64"
        When call validate_expected_arch
        The status should be success
      End
    End

    Context 'invalid expected architectures'
      It '[Error] T-VEN-VEA-03: rejects x86_64 (not canonical)'
        EXPECTED_ARCH="x86_64"
        When call validate_expected_arch
        The status should be failure
      End

      It '[Error] T-VEN-VEA-04: rejects mips'
        EXPECTED_ARCH="mips"
        When call validate_expected_arch
        The status should be failure
      End

      It '[Error] T-VEN-VEA-05: rejects empty value'
        EXPECTED_ARCH=""
        When call validate_expected_arch
        The status should be failure
      End

      It '[Error] T-VEN-VEA-06: rejects aarch64 (raw value before normalization)'
        EXPECTED_ARCH="aarch64"
        When call validate_expected_arch
        The status should be failure
      End

      It '[Error] T-VEN-VEA-07: rejects x64 (alias not accepted)'
        EXPECTED_ARCH="x64"
        When call validate_expected_arch
        The status should be failure
      End
    End
  End

  Describe 'T-VEN-ISA: is_supported_architecture()'
    Context 'with valid architectures'
      It '[Normal] T-VEN-ISA-01: validates x86_64 architecture'
        When call is_supported_architecture "x86_64"
        The status should be success
      End

      It '[Normal] T-VEN-ISA-02: validates aarch64 architecture'
        When call is_supported_architecture "aarch64"
        The status should be success
      End

      It '[Normal] T-VEN-ISA-03: validates amd64 architecture'
        When call is_supported_architecture "amd64"
        The status should be success
      End

      It '[Normal] T-VEN-ISA-04: validates arm64 architecture'
        When call is_supported_architecture "arm64"
        The status should be success
      End
    End

    Context 'with invalid architectures'
      It '[Error] T-VEN-ISA-05: rejects unsupported architecture'
        When call is_supported_architecture "mips"
        The status should be failure
      End

      It '[Error] T-VEN-ISA-06: rejects riscv architecture'
        When call is_supported_architecture "riscv"
        The status should be failure
      End

      It '[Error] T-VEN-ISA-07: rejects empty string'
        When call is_supported_architecture ""
        The status should be failure
      End

      It '[Error] T-VEN-ISA-08: rejects 32bit arm'
        When call is_supported_architecture "arm"
        The status should be failure
      End

      It '[Error] T-VEN-ISA-09: rejects 32bit i686'
        When call is_supported_architecture "i686"
        The status should be failure
      End
    End
  End

  Describe 'T-VEN-VAM: validate_arch_match()'
    BeforeEach 'setup_arch_match'
    AfterEach 'cleanup_arch_match'

    setup_arch_match() {
      EXPECTED_ARCH=""
      NORMALIZED_ARCH=""
    }

    cleanup_arch_match() {
      unset EXPECTED_ARCH NORMALIZED_ARCH
    }

    Context 'matching architectures'
      It '[Normal] T-VEN-VAM-01: returns success when both are amd64'
        EXPECTED_ARCH="amd64"
        NORMALIZED_ARCH="amd64"
        When call validate_arch_match
        The status should be success
      End

      It '[Normal] T-VEN-VAM-02: returns success when both are arm64'
        EXPECTED_ARCH="arm64"
        NORMALIZED_ARCH="arm64"
        When call validate_arch_match
        The status should be success
      End
    End

    Context 'mismatching architectures'
      It '[Error] T-VEN-VAM-03: returns failure when amd64 vs arm64'
        EXPECTED_ARCH="amd64"
        NORMALIZED_ARCH="arm64"
        When call validate_arch_match
        The status should be failure
      End

      It '[Error] T-VEN-VAM-04: returns failure when arm64 vs amd64'
        EXPECTED_ARCH="arm64"
        NORMALIZED_ARCH="amd64"
        When call validate_arch_match
        The status should be failure
      End
    End

    Context 'edge cases with empty values'
      It '[Edge] T-VEN-VAM-05: returns success when both EXPECTED_ARCH and NORMALIZED_ARCH are empty'
        When call validate_arch_match
        The status should be success
      End

      It '[Edge] T-VEN-VAM-06: returns failure when EXPECTED_ARCH is empty but NORMALIZED_ARCH is amd64'
        NORMALIZED_ARCH="amd64"
        When call validate_arch_match
        The status should be failure
      End
    End
  End
End
