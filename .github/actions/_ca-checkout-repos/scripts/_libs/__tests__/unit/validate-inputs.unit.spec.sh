#!/usr/bin/env bash
# src: .github/actions/_ca-checkout-repos/scripts/_libs/__tests__/unit/validate-inputs.unit.spec.sh
# @(#) : unit tests for _ca-checkout-repos input validation (resolve_version_mode, validate_checkout_path)
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash

Include "${SHELLSPEC_PROJECT_ROOT}/.github/actions/_ca-checkout-repos/scripts/_libs/validate-inputs.lib.sh"

# ─── Helpers

# expected_rejection <value>: the one ::error:: line resolve_version_mode prints
# on stderr when it rejects <value>
expected_rejection() {
  printf '::error::version-required: must be "true" or "false" (got: '"'"'%s'"'"')' "$1"
}

# expected_absolute_rejection <value>: the one ::error:: line validate_checkout_path
# prints on stderr when it rejects the absolute path <value>
expected_absolute_rejection() {
  printf "::error::path: must be relative to the workspace (got: '%s')" "$1"
}

# expected_dotdot_rejection <value>: the one ::error:: line validate_path prints
# on stderr when <value> contains a '..' path segment
expected_dotdot_rejection() {
  printf "::error::path: must not contain '..' (got: '%s')" "$1"
}

# expected_whitespace_rejection <value>: the one ::error:: line validate_path
# prints on stderr when <value> contains whitespace (tabs are not escaped)
expected_whitespace_rejection() {
  printf "::error::path: must not contain whitespace (got: '%s')" "$1"
}

# expected_outside_rejection <value>: the one ::error:: line validate_path
# prints on stderr when <value> resolves outside the root (e.g. through a symlink)
expected_outside_rejection() {
  printf "::error::path: must not resolve outside the root (got: '%s')" "$1"
}

# ─── Tests

Describe 'T-CCR-RVM: resolve_version_mode'
  Describe 'Given: a version-required input of "true"'
    Describe 'When: resolve_version_mode is called'
      Describe 'Then: [T-01-01] - the validate-config-inputs mode word is printed'
        It '[Normal] T-CCR-RVM-01: "true" → prints "required" and exits 0'
          When call resolve_version_mode "true"
          The status should equal 0
          The stdout should equal "required"
          The stderr should equal ""
        End
      End
    End
  End

  Describe 'Given: a version-required input of "false"'
    Describe 'When: resolve_version_mode is called'
      Describe 'Then: [T-01-01] - the validate-config-inputs mode word is printed'
        It '[Normal] T-CCR-RVM-02: "false" → prints "optional" and exits 0'
          When call resolve_version_mode "false"
          The status should equal 0
          The stdout should equal "optional"
          The stderr should equal ""
        End
      End
    End
  End

  Describe 'Given: a non-empty version-required input that is not exactly lowercase "true" or "false"'
    Describe 'When: resolve_version_mode is called'
      Describe 'Then: [T-01-02] - the value is rejected with one ::error:: line (case-sensitive)'
        It '[Error] T-CCR-RVM-03: "TRUE" → exits 1 with one ::error:: line'
          When call resolve_version_mode "TRUE"
          The status should equal 1
          The stdout should equal ""
          The stderr should equal "$(expected_rejection "TRUE")"
        End

        It '[Error] T-CCR-RVM-04: "True" → exits 1 with one ::error:: line'
          When call resolve_version_mode "True"
          The status should equal 1
          The stdout should equal ""
          The stderr should equal "$(expected_rejection "True")"
        End

        It '[Error] T-CCR-RVM-05: "FALSE" → exits 1 with one ::error:: line'
          When call resolve_version_mode "FALSE"
          The status should equal 1
          The stdout should equal ""
          The stderr should equal "$(expected_rejection "FALSE")"
        End

        It '[Error] T-CCR-RVM-06: "yes" → exits 1 with one ::error:: line'
          When call resolve_version_mode "yes"
          The status should equal 1
          The stdout should equal ""
          The stderr should equal "$(expected_rejection "yes")"
        End

        It '[Error] T-CCR-RVM-07: "1" → exits 1 with one ::error:: line'
          When call resolve_version_mode "1"
          The status should equal 1
          The stdout should equal ""
          The stderr should equal "$(expected_rejection "1")"
        End
      End
    End
  End

  Describe 'Given: an empty version-required input or "true"/"false" with surrounding whitespace'
    Describe 'When: resolve_version_mode is called'
      Describe 'Then: [T-01-03] - the value is rejected as is, without trimming'
        It '[Edge] T-CCR-RVM-08: "" → exits 1 with one ::error:: line'
          When call resolve_version_mode ""
          The status should equal 1
          The stdout should equal ""
          The stderr should equal "$(expected_rejection "")"
        End

        It '[Edge] T-CCR-RVM-09: " true" → exits 1 with one ::error:: line'
          When call resolve_version_mode " true"
          The status should equal 1
          The stdout should equal ""
          The stderr should equal "$(expected_rejection " true")"
        End

        It '[Edge] T-CCR-RVM-10: "true " → exits 1 with one ::error:: line'
          When call resolve_version_mode "true "
          The status should equal 1
          The stdout should equal ""
          The stderr should equal "$(expected_rejection "true ")"
        End
      End
    End
  End
End

Describe 'T-CCR-VCP: validate_checkout_path'
  setup_root() {
    _ROOT="$(mktemp -d)"
    _OUTSIDE="$(mktemp -d)"
  }
  cleanup_root() { rm -rf -- "$_ROOT" "$_OUTSIDE"; }
  BeforeEach 'setup_root'
  AfterEach 'cleanup_root'

  Describe 'Given: a workspace-relative path inside the root'
    Describe 'When: validate_checkout_path is called'
      Describe 'Then: [T-02-01] - the path is accepted silently'
        It '[Normal] T-CCR-VCP-01: "configs/security-configs" → exits 0 with no output'
          When call validate_checkout_path "configs/security-configs" "$_ROOT"
          The status should equal 0
          The stdout should equal ""
          The stderr should equal ""
        End

        It '[Normal] T-CCR-VCP-02: "configs/global-configs" → exits 0 with no output'
          When call validate_checkout_path "configs/global-configs" "$_ROOT"
          The status should equal 0
          The stdout should equal ""
          The stderr should equal ""
        End

        It '[Normal] T-CCR-VCP-03: "vendor/other-repo" (outside configs/) → exits 0 with no output'
          When call validate_checkout_path "vendor/other-repo" "$_ROOT"
          The status should equal 0
          The stdout should equal ""
          The stderr should equal ""
        End
      End
    End
  End

  Describe 'Given: an absolute path (starting with "/")'
    Describe 'When: validate_checkout_path is called'
      Describe 'Then: [T-02-02] - the path is rejected with one ::error:: line naming "path"'
        It '[Error] T-CCR-VCP-04: "<root>/configs/x" (absolute, inside the root) → exits 1 with one ::error:: line'
          When call validate_checkout_path "$_ROOT/configs/x" "$_ROOT"
          The status should equal 1
          The stdout should equal ""
          The stderr should equal "$(expected_absolute_rejection "$_ROOT/configs/x")"
        End

        It '[Error] T-CCR-VCP-05: "/tmp/x" (absolute, outside the root) → exits 1 with one ::error:: line'
          When call validate_checkout_path "/tmp/x" "$_ROOT"
          The status should equal 1
          The stdout should equal ""
          The stderr should equal "$(expected_absolute_rejection "/tmp/x")"
        End

        It '[Error] T-CCR-VCP-06: "/" (filesystem root) → exits 1 with one ::error:: line'
          When call validate_checkout_path "/" "$_ROOT"
          The status should equal 1
          The stdout should equal ""
          The stderr should equal "$(expected_absolute_rejection "/")"
        End
      End
    End
  End

  Describe 'Given: a relative path that the shared validate_path rejects'
    Describe 'When: validate_checkout_path is called'
      Describe 'Then: [T-02-03] - the path is rejected with the one ::error:: line from validate_path'
        It '[Edge] T-CCR-VCP-07: "" (empty) → exits 1 with one ::error:: line'
          When call validate_checkout_path "" "$_ROOT"
          The status should equal 1
          The stdout should equal ""
          The stderr should equal "::error::path: value must not be empty"
        End

        It '[Error] T-CCR-VCP-08: ".." → exits 1 with one ::error:: line'
          When call validate_checkout_path ".." "$_ROOT"
          The status should equal 1
          The stdout should equal ""
          The stderr should equal "$(expected_dotdot_rejection "..")"
        End

        It '[Error] T-CCR-VCP-09: "../outside" → exits 1 with one ::error:: line'
          When call validate_checkout_path "../outside" "$_ROOT"
          The status should equal 1
          The stdout should equal ""
          The stderr should equal "$(expected_dotdot_rejection "../outside")"
        End

        It '[Error] T-CCR-VCP-10: "configs/../../x" → exits 1 with one ::error:: line'
          When call validate_checkout_path "configs/../../x" "$_ROOT"
          The status should equal 1
          The stdout should equal ""
          The stderr should equal "$(expected_dotdot_rejection "configs/../../x")"
        End

        It '[Error] T-CCR-VCP-11: "configs/a b" (space) → exits 1 with one ::error:: line'
          When call validate_checkout_path "configs/a b" "$_ROOT"
          The status should equal 1
          The stdout should equal ""
          The stderr should equal "$(expected_whitespace_rejection "configs/a b")"
        End

        It '[Edge] T-CCR-VCP-12: "configs/a<TAB>b" (tab) → exits 1 with one ::error:: line'
          When call validate_checkout_path $'configs/a\tb' "$_ROOT"
          The status should equal 1
          The stdout should equal ""
          The stderr should equal "$(expected_whitespace_rejection $'configs/a\tb')"
        End
      End
    End
  End

  Describe 'Given: a relative path through a symlink in the root that points outside the root'
    link_outside() { ln -s "$_OUTSIDE" "$_ROOT/link"; }
    BeforeEach 'link_outside'

    Describe 'When: validate_checkout_path is called'
      Describe 'Then: [T-01-01] - the path is rejected with the one ::error:: line from validate_path'
        It '[Error] T-CCR-VCP-13: "link" (symlink to a directory outside the root) → exits 1 with one ::error:: line'
          When call validate_checkout_path "link" "$_ROOT"
          The status should equal 1
          The stdout should equal ""
          The stderr should equal "$(expected_outside_rejection "link")"
        End
      End
    End
  End

  Describe 'Given: a relative boundary value that the shared validate_path accepts'
    Describe 'When: validate_checkout_path is called'
      Describe 'Then: [T-01-02] - the path is accepted silently'
        It '[Edge] T-CCR-VCP-14: "configs/a..b" (".." only inside a segment) → exits 0 with no output'
          When call validate_checkout_path "configs/a..b" "$_ROOT"
          The status should equal 0
          The stdout should equal ""
          The stderr should equal ""
        End

        It '[Edge] T-CCR-VCP-15: "configs/not-yet" (does not exist yet) → exits 0 with no output'
          When call validate_checkout_path "configs/not-yet" "$_ROOT"
          The status should equal 0
          The stdout should equal ""
          The stderr should equal ""
        End

        It '[Edge] T-CCR-VCP-16: "./configs/x" ("./" prefix) → exits 0 with no output'
          When call validate_checkout_path "./configs/x" "$_ROOT"
          The status should equal 0
          The stdout should equal ""
          The stderr should equal ""
        End
      End
    End
  End
End
