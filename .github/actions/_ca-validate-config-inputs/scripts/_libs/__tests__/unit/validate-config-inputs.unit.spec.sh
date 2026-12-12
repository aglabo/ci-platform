#!/usr/bin/env bash
# src: .github/actions/_ca-validate-config-inputs/scripts/_libs/__tests__/unit/validate-config-inputs.unit.spec.sh
# @(#) : unit tests for validate_config_version (config version input validation)
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash
# shellcheck disable=SC1107

Include "${SHELLSPEC_PROJECT_ROOT}/.github/actions/_ca-validate-config-inputs/scripts/_libs/validate-config-inputs.lib.sh"

# ─── Tests

Describe 'T-VCI-VCV: validate_config_version'
  Describe 'Given: a full v<X>.<Y>.<Z> version and required mode'
    Describe 'When: validate_config_version is called'
      Describe 'Then: [T-01-01] - full version is accepted silently'
        It '[Normal] T-VCI-VCV-01: "v0.0.1" + required → exits 0 with no output'
          When call validate_config_version "v0.0.1" "security-version" required
          The status should equal 0
          The stdout should equal ""
          The stderr should equal ""
        End

        It '[Normal] T-VCI-VCV-02: "v1.2.3" + required → exits 0 with no output'
          When call validate_config_version "v1.2.3" "security-version" required
          The status should equal 0
          The stdout should equal ""
          The stderr should equal ""
        End

        It '[Edge] T-VCI-VCV-21: "v0.0.0" (all-zero minimum) + required → exits 0 with no output'
          When call validate_config_version "v0.0.0" "security-version" required
          The status should equal 0
          The stdout should equal ""
          The stderr should equal ""
        End

        It '[Edge] T-VCI-VCV-22: "v10.200.3000" (multi-digit components) + required → exits 0 with no output'
          When call validate_config_version "v10.200.3000" "security-version" required
          The status should equal 0
          The stdout should equal ""
          The stderr should equal ""
        End
      End
    End
  End

  Describe 'Given: a full v<X>.<Y>.<Z> version and optional mode'
    Describe 'When: validate_config_version is called'
      Describe 'Then: [T-01-01] - full version is accepted silently'
        It '[Normal] T-VCI-VCV-03: "v1.2.3" + optional → exits 0 with no output'
          When call validate_config_version "v1.2.3" "latest-version" optional
          The status should equal 0
          The stdout should equal ""
          The stderr should equal ""
        End
      End
    End
  End

  Describe 'Given: an empty value and optional mode'
    Describe 'When: validate_config_version is called'
      Describe 'Then: [T-01-01] - empty value is accepted silently'
        It '[Normal] T-VCI-VCV-04: "" + optional → exits 0 with no output'
          When call validate_config_version "" "latest-version" optional
          The status should equal 0
          The stdout should equal ""
          The stderr should equal ""
        End
      End
    End
  End

  Describe 'Given: a whitespace-only value and optional mode'
    Describe 'When: validate_config_version is run'
      Describe 'Then: [T-01-02] - whitespace-only value is rejected as an invalid value, not as empty'
        It '[Edge] T-VCI-VCV-23: "   " + optional → exits 1 with an invalid-value error'
          When run validate_config_version "   " "latest-version" optional
          The status should equal 1
          The stdout should equal ""
          The stderr should equal "::error::latest-version: invalid value '   '. Expected: ^v[0-9]+\.[0-9]+\.[0-9]+\$"
          The stderr should not include "must not be empty"
        End

        It '[Edge] T-VCI-VCV-24: " " (single space) + optional → exits 1 with an invalid-value error'
          When run validate_config_version " " "latest-version" optional
          The status should equal 1
          The stdout should equal ""
          The stderr should equal "::error::latest-version: invalid value ' '. Expected: ^v[0-9]+\.[0-9]+\.[0-9]+\$"
          The stderr should not include "must not be empty"
        End

        It '[Error] T-VCI-VCV-33: tab-only value + optional → exits 1 with an invalid-value error'
          When run validate_config_version $'\t' "latest-version" optional
          The status should equal 1
          The stdout should equal ""
          The stderr should equal "::error::latest-version: invalid value '"$'\t'"'. Expected: ^v[0-9]+\.[0-9]+\.[0-9]+\$"
          The stderr should not include "must not be empty"
        End
      End
    End
  End

  Describe 'Given: an empty or whitespace-only value and required mode'
    Describe 'When: validate_config_version is run'
      Describe 'Then: [T-01-02] - empty or whitespace-only value is rejected as must-not-be-empty'
        It '[Error] T-VCI-VCV-05: "" + required → exits 1 with a must-not-be-empty ::error::'
          When run validate_config_version "" "security-version" required
          The status should equal 1
          The stdout should equal ""
          The stderr should equal "::error::validate-config-inputs: security-version must not be empty"
        End

        It '[Edge] T-VCI-VCV-06: "   " (whitespace-only) + required → exits 1 with a must-not-be-empty ::error::'
          When run validate_config_version "   " "security-version" required
          The status should equal 1
          The stdout should equal ""
          The stderr should equal "::error::validate-config-inputs: security-version must not be empty"
        End

        It '[Edge] T-VCI-VCV-31: tab-only value + required → exits 1 with a must-not-be-empty ::error::'
          When run validate_config_version $'\t' "security-version" required
          The status should equal 1
          The stdout should equal ""
          The stderr should equal "::error::validate-config-inputs: security-version must not be empty"
        End

        It '[Edge] T-VCI-VCV-32: mixed space and tab whitespace-only value + required → exits 1 with a must-not-be-empty ::error::'
          When run validate_config_version $' \t ' "security-version" required
          The status should equal 1
          The stdout should equal ""
          The stderr should equal "::error::validate-config-inputs: security-version must not be empty"
        End
      End
    End
  End

  Describe 'Given: a value not in v<X>.<Y>.<Z> form and required mode'
    Describe 'When: validate_config_version is run'
      Describe 'Then: [T-01-03] - malformed version is rejected with an invalid-value error'
        It '[Error] T-VCI-VCV-07: commit SHA + required → exits 1 with an invalid-value error'
          When run validate_config_version "3d3c42e5aac5ba805825da76410c181273ba90b1" "security-version" required
          The status should equal 1
          The stdout should equal ""
          The stderr should equal "::error::security-version: invalid value '3d3c42e5aac5ba805825da76410c181273ba90b1'. Expected: ^v[0-9]+\.[0-9]+\.[0-9]+\$"
        End

        It '[Error] T-VCI-VCV-08: branch name "main" + required → exits 1 with an invalid-value error'
          When run validate_config_version "main" "security-version" required
          The status should equal 1
          The stdout should equal ""
          The stderr should equal "::error::security-version: invalid value 'main'. Expected: ^v[0-9]+\.[0-9]+\.[0-9]+\$"
        End

        It '[Error] T-VCI-VCV-09: "1.2.3" (no v prefix) + required → exits 1 with an invalid-value error'
          When run validate_config_version "1.2.3" "security-version" required
          The status should equal 1
          The stdout should equal ""
          The stderr should equal "::error::security-version: invalid value '1.2.3'. Expected: ^v[0-9]+\.[0-9]+\.[0-9]+\$"
        End

        It '[Error] T-VCI-VCV-10: "1" (bare major) + required → exits 1 with an invalid-value error'
          When run validate_config_version "1" "security-version" required
          The status should equal 1
          The stdout should equal ""
          The stderr should equal "::error::security-version: invalid value '1'. Expected: ^v[0-9]+\.[0-9]+\.[0-9]+\$"
        End

        It '[Error] T-VCI-VCV-11: "v1.2" (partial version) + required → exits 1 with an invalid-value error'
          When run validate_config_version "v1.2" "security-version" required
          The status should equal 1
          The stdout should equal ""
          The stderr should equal "::error::security-version: invalid value 'v1.2'. Expected: ^v[0-9]+\.[0-9]+\.[0-9]+\$"
        End

        It '[Error] T-VCI-VCV-25: "v1.2.3.4" (four components) + required → exits 1 with an invalid-value error'
          When run validate_config_version "v1.2.3.4" "security-version" required
          The status should equal 1
          The stdout should equal ""
          The stderr should equal "::error::security-version: invalid value 'v1.2.3.4'. Expected: ^v[0-9]+\.[0-9]+\.[0-9]+\$"
        End

        It '[Error] T-VCI-VCV-26: "v1.2.3-rc1" (pre-release suffix) + required → exits 1 with an invalid-value error'
          When run validate_config_version "v1.2.3-rc1" "security-version" required
          The status should equal 1
          The stdout should equal ""
          The stderr should equal "::error::security-version: invalid value 'v1.2.3-rc1'. Expected: ^v[0-9]+\.[0-9]+\.[0-9]+\$"
        End

        It '[Edge] T-VCI-VCV-27: "V1.2.3" (uppercase prefix) + required → exits 1 with an invalid-value error'
          When run validate_config_version "V1.2.3" "security-version" required
          The status should equal 1
          The stdout should equal ""
          The stderr should equal "::error::security-version: invalid value 'V1.2.3'. Expected: ^v[0-9]+\.[0-9]+\.[0-9]+\$"
        End

        It '[Edge] T-VCI-VCV-28: " v1.2.3" (leading space) + required → exits 1 with an invalid-value error'
          When run validate_config_version " v1.2.3" "security-version" required
          The status should equal 1
          The stdout should equal ""
          The stderr should equal "::error::security-version: invalid value ' v1.2.3'. Expected: ^v[0-9]+\.[0-9]+\.[0-9]+\$"
        End

        It '[Edge] T-VCI-VCV-29: "v1.2.3 " (trailing space) + required → exits 1 with an invalid-value error'
          When run validate_config_version "v1.2.3 " "security-version" required
          The status should equal 1
          The stdout should equal ""
          The stderr should equal "::error::security-version: invalid value 'v1.2.3 '. Expected: ^v[0-9]+\.[0-9]+\.[0-9]+\$"
        End

        It '[Edge] T-VCI-VCV-30: "vv1.2.3" (double prefix) + required → exits 1 with an invalid-value error'
          When run validate_config_version "vv1.2.3" "security-version" required
          The status should equal 1
          The stdout should equal ""
          The stderr should equal "::error::security-version: invalid value 'vv1.2.3'. Expected: ^v[0-9]+\.[0-9]+\.[0-9]+\$"
        End

        It '[Error] T-VCI-VCV-34: leading tab + "v1.2.3" + required → exits 1 with an invalid-value error, not must-not-be-empty'
          When run validate_config_version $'\tv1.2.3' "security-version" required
          The status should equal 1
          The stdout should equal ""
          The stderr should equal "::error::security-version: invalid value '"$'\t'"v1.2.3'. Expected: ^v[0-9]+\.[0-9]+\.[0-9]+\$"
          The stderr should not include "must not be empty"
        End
      End
    End
  End

  Describe 'Given: a value not in v<X>.<Y>.<Z> form and optional mode'
    Describe 'When: validate_config_version is run'
      Describe 'Then: [T-01-04] - malformed version is rejected with an invalid-value error'
        It '[Error] T-VCI-VCV-12: commit SHA + optional → exits 1 with an invalid-value error'
          When run validate_config_version "3d3c42e5aac5ba805825da76410c181273ba90b1" "latest-version" optional
          The status should equal 1
          The stdout should equal ""
          The stderr should equal "::error::latest-version: invalid value '3d3c42e5aac5ba805825da76410c181273ba90b1'. Expected: ^v[0-9]+\.[0-9]+\.[0-9]+\$"
        End

        It '[Error] T-VCI-VCV-13: branch name "main" + optional → exits 1 with an invalid-value error'
          When run validate_config_version "main" "latest-version" optional
          The status should equal 1
          The stdout should equal ""
          The stderr should equal "::error::latest-version: invalid value 'main'. Expected: ^v[0-9]+\.[0-9]+\.[0-9]+\$"
        End

        It '[Error] T-VCI-VCV-14: "1.2.3" (no v prefix) + optional → exits 1 with an invalid-value error'
          When run validate_config_version "1.2.3" "latest-version" optional
          The status should equal 1
          The stdout should equal ""
          The stderr should equal "::error::latest-version: invalid value '1.2.3'. Expected: ^v[0-9]+\.[0-9]+\.[0-9]+\$"
        End

        It '[Error] T-VCI-VCV-15: "1" (bare major) + optional → exits 1 with an invalid-value error'
          When run validate_config_version "1" "latest-version" optional
          The status should equal 1
          The stdout should equal ""
          The stderr should equal "::error::latest-version: invalid value '1'. Expected: ^v[0-9]+\.[0-9]+\.[0-9]+\$"
        End

        It '[Error] T-VCI-VCV-16: "v1.2" (partial version) + optional → exits 1 with an invalid-value error'
          When run validate_config_version "v1.2" "latest-version" optional
          The status should equal 1
          The stdout should equal ""
          The stderr should equal "::error::latest-version: invalid value 'v1.2'. Expected: ^v[0-9]+\.[0-9]+\.[0-9]+\$"
        End
      End
    End
  End

  Describe 'Given: a mode other than exactly required or optional'
    Describe 'When: validate_config_version is run'
      Describe 'Then: [T-01-05] - invalid mode is rejected with an invalid-mode error'
        It '[Error] T-VCI-VCV-17: "v1.2.3" + mandatory → exits 1 with an invalid-mode error'
          When run validate_config_version "v1.2.3" "security-version" mandatory
          The status should equal 1
          The stdout should equal ""
          The stderr should equal "::error::validate-config-inputs: invalid mode 'mandatory' for security-version (expected: required|optional)"
        End

        It '[Error] T-VCI-VCV-18: "" + mandatory → exits 1 with an invalid-mode error'
          When run validate_config_version "" "security-version" mandatory
          The status should equal 1
          The stdout should equal ""
          The stderr should equal "::error::validate-config-inputs: invalid mode 'mandatory' for security-version (expected: required|optional)"
        End

        It '[Edge] T-VCI-VCV-19: "v1.2.3" + "" (empty mode) → exits 1 with an invalid-mode error'
          When run validate_config_version "v1.2.3" "security-version" ""
          The status should equal 1
          The stdout should equal ""
          The stderr should equal "::error::validate-config-inputs: invalid mode '' for security-version (expected: required|optional)"
        End

        It '[Edge] T-VCI-VCV-20: "v1.2.3" + "Required" (case variant) → exits 1 with an invalid-mode error'
          When run validate_config_version "v1.2.3" "security-version" Required
          The status should equal 1
          The stdout should equal ""
          The stderr should equal "::error::validate-config-inputs: invalid mode 'Required' for security-version (expected: required|optional)"
        End
      End
    End
  End

  # Sourcing runs in a fresh bash: this spec's own Include already set the load guards.
  Describe 'Given: the lib is sourced by a caller'
    lib_dir="${SHELLSPEC_PROJECT_ROOT}/.github/actions/_ca-validate-config-inputs/scripts/_libs"
    lib_path="${lib_dir}/validate-config-inputs.lib.sh"

    Describe 'When: the caller has set SCRIPT_DIR'
      Describe 'Then: [T-02-01] - the caller SCRIPT_DIR is kept and validation still works'
        It '[Normal] T-VCI-VCV-35: SCRIPT_DIR=/caller/dir + "v1.2.3" + required → SCRIPT_DIR kept, exits 0 with no error'
          When run bash -c 'SCRIPT_DIR=/caller/dir; . "$1"; printf "%s\n" "$SCRIPT_DIR"; validate_config_version "v1.2.3" "security-version" required' _ "$lib_path"
          The status should equal 0
          The stdout should equal "/caller/dir"
          The stderr should equal ""
        End

        It '[Error] T-VCI-VCV-36: SCRIPT_DIR=/caller/dir + "main" + required → exits 1 with the symbol error (validate_symbol loaded)'
          When run bash -c 'SCRIPT_DIR=/caller/dir; . "$1"; validate_config_version "main" "security-version" required' _ "$lib_path"
          The status should equal 1
          The stdout should equal ""
          The stderr should equal "::error::security-version: invalid value 'main'. Expected: ^v[0-9]+\.[0-9]+\.[0-9]+\$"
        End
      End
    End

    Describe 'When: the caller has not set SCRIPT_DIR'
      Describe 'Then: [T-02-02] - SCRIPT_DIR stays unset'
        It '[Edge] T-VCI-VCV-37: SCRIPT_DIR unset + "v1.2.3" + required → SCRIPT_DIR still unset, exits 0 with no error'
          When run bash -c 'unset SCRIPT_DIR; . "$1"; printf "%s\n" "${SCRIPT_DIR-unset}"; validate_config_version "v1.2.3" "security-version" required' _ "$lib_path"
          The status should equal 0
          The stdout should equal "unset"
          The stderr should equal ""
        End
      End
    End

    Describe 'When: the lib is sourced by a bare filename from its own directory'
      Describe 'Then: [T-02-03] - validation.lib.sh is still found and validation works'
        It '[Edge] T-VCI-VCV-38: cd to the lib dir, source by bare filename + "v1.2.3" + required → exits 0 with no error'
          When run bash -c 'cd "$1" && . validate-config-inputs.lib.sh && validate_config_version "v1.2.3" "security-version" required' _ "$lib_dir"
          The status should equal 0
          The stdout should equal ""
          The stderr should equal ""
        End
      End
    End
  End
End
