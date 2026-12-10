#!/usr/bin/env bash
# src: .github/actions/ca-validate-environment/scripts/__tests__/validate-apps/unit/validate-app-format.unit.spec.sh
# @(#) : unit tests for validate_app_format in validate-apps.sh
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash
# shellcheck disable=SC2034,SC2154

# Test suite for validate_app_format function
# Tests:
#   1. Field count validation (2 or 4 pipe-delimited fields)
#   2. Command name security (relative paths, shell metacharacters)

Describe 'T-VEN-VAF: validate_app_format()'
  # Get absolute path to script
  SCRIPT_DIR="${SHELLSPEC_PROJECT_ROOT}/.github/actions/ca-validate-environment/scripts"
  SCRIPT_PATH="${SCRIPT_DIR}/validate-apps.sh"

  # Mock GITHUB_OUTPUT
  export GITHUB_OUTPUT="/dev/null"

  # Source the script to load functions
  Include "$SCRIPT_PATH"

  Context 'valid formats'
    It '[Normal] T-VEN-VAF-01: accepts 2-field format (cmd|app_name)'
      When call validate_app_format "git|Git"
      The status should be success
      The line 1 of output should start with "SUCCESS:"
      The lines of output should equal 1
    End

    It '[Normal] T-VEN-VAF-02: accepts 4-field format (cmd|app_name|version_extractor|min_version)'
      When call validate_app_format "docker|Docker|regex:([0-9.]+)|20.0"
      The status should be success
      The line 1 of output should start with "SUCCESS:"
      The lines of output should equal 1
    End

    It '[Normal] T-VEN-VAF-03: allows empty field at end (4 fields: cmd|app|extractor|)'
      When call validate_app_format "docker|Docker|regex:([0-9.]+)|"
      The status should be success
      The line 1 of output should start with "SUCCESS:"
      The lines of output should equal 1
    End

    It '[Normal] T-VEN-VAF-04: allows empty fields in 4-field format (cmd|app||min)'
      When call validate_app_format "curl|cURL||7.0"
      The status should be success
      The line 1 of output should start with "SUCCESS:"
      The lines of output should equal 1
    End

    It '[Normal] T-VEN-VAF-05: accepts app_name with unicode characters'
      When call validate_app_format "app|アプリ||"
      The status should be success
      The line 1 of output should start with "SUCCESS:"
      The lines of output should equal 1
    End
  End

  Context 'invalid formats'
    It '[Error] T-VEN-VAF-06: rejects 1-field format (no pipes)'
      When call validate_app_format "git"
      The status should be failure
      The line 1 of output should start with "ERROR:"
      The line 1 of output should include "expected 2 or 4 fields"
      The line 1 of output should include "got 1"
      The stderr should include "::error::"
    End

    It '[Error] T-VEN-VAF-07: rejects 3-field format (cmd|app_name|version_extractor)'
      When call validate_app_format "node|Node.js|regex:v([0-9.]+)"
      The status should be failure
      The line 1 of output should start with "ERROR:"
      The line 1 of output should include "expected 2 or 4 fields"
      The line 1 of output should include "got 3"
      The stderr should include "::error::"
    End

    It '[Error] T-VEN-VAF-08: rejects 3-field format (cmd|app|extractor)'
      When call validate_app_format "curl|cURL|regex:([0-9.]+)"
      The status should be failure
      The line 1 of output should start with "ERROR:"
      The line 1 of output should include "expected 2 or 4 fields"
      The line 1 of output should include "got 3"
      The stderr should include "::error::"
    End

    It '[Error] T-VEN-VAF-09: rejects 5-field format (too many pipes)'
      When call validate_app_format "git|Git|regex:v([0-9.]+)|2.0|extra"
      The status should be failure
      The line 1 of output should start with "ERROR:"
      The line 1 of output should include "expected 2 or 4 fields"
      The line 1 of output should include "got 5"
      The stderr should include "::error::"
    End

    It '[Error] T-VEN-VAF-10: rejects 6-field format'
      When call validate_app_format "a|b|c|d|e|f"
      The status should be failure
      The line 1 of output should start with "ERROR:"
      The line 1 of output should include "expected 2 or 4 fields"
      The line 1 of output should include "got 6"
      The stderr should include "::error::"
    End

    It '[Error] T-VEN-VAF-11: rejects 0-field format (empty string is considered 1 field)'
      When call validate_app_format ""
      The status should be failure
      The line 1 of output should start with "ERROR:"
      The stderr should include "::error::"
    End
  End

  Context 'error messages'
    It '[Error] T-VEN-VAF-12: outputs ERROR status with message'
      When call validate_app_format "invalid"
      The status should be failure
      The line 1 of output should start with "ERROR:"
      The stderr should include "::error::"
    End

    It '[Error] T-VEN-VAF-13: includes the invalid line in stderr'
      When call validate_app_format "invalid_line"
      The status should be failure
      The line 1 of output should start with "ERROR:"
      The stderr should include "invalid_line"
    End

    It '[Error] T-VEN-VAF-14: shows actual field count in message'
      When call validate_app_format "one|two|three|four|five|six"
      The status should be failure
      The line 1 of output should start with "ERROR:"
      The line 1 of output should include "got 6"
      The stderr should include "::error::"
      The stderr should include "one|two|three|four|five|six"
    End
  End

  Context 'security: relative path rejection'
    It '[Error] T-VEN-VAF-15: rejects relative path with ./ prefix'
      When call validate_app_format "./malicious|App"
      The status should be failure
      The line 1 of output should start with "ERROR:"
      The line 1 of output should include "relative path"
      The stderr should include "::error::"
    End

    It '[Error] T-VEN-VAF-16: rejects relative path with ../ prefix'
      When call validate_app_format "../malicious|App"
      The status should be failure
      The line 1 of output should start with "ERROR:"
      The line 1 of output should include "relative path"
      The stderr should include "::error::"
    End

    It '[Error] T-VEN-VAF-17: rejects embedded ./ in path'
      When call validate_app_format "/usr/./bin/malicious|App"
      The status should be failure
      The line 1 of output should start with "ERROR:"
      The line 1 of output should include "relative path"
      The stderr should include "::error::"
    End

    It '[Error] T-VEN-VAF-18: rejects embedded ../ in path'
      When call validate_app_format "/usr/../bin/malicious|App"
      The status should be failure
      The line 1 of output should start with "ERROR:"
      The line 1 of output should include "relative path"
      The stderr should include "::error::"
    End

    It '[Normal] T-VEN-VAF-19: allows absolute paths without relative components'
      When call validate_app_format "/usr/bin/git|Git"
      The status should be success
      The line 1 of output should start with "SUCCESS:"
    End
  End

  Context 'security: shell metacharacter rejection'
    It '[Error] T-VEN-VAF-20: rejects semicolon in command name'
      When call validate_app_format "git;rm -rf|Malicious"
      The status should be failure
      The line 1 of output should start with "ERROR:"
      The line 1 of output should include "metacharacters"
      The stderr should include "::error::"
    End

    # Note: Pipe character (|) test is omitted because it's used as field delimiter
    # A pipe in the cmd field would be interpreted as delimiter, causing field count error
    # This is structurally prevented by the pipe-delimited format itself

    It '[Error] T-VEN-VAF-21: rejects ampersand in command name'
      When call validate_app_format "git&|App"
      The status should be failure
      The line 1 of output should start with "ERROR:"
      The line 1 of output should include "metacharacters"
      The stderr should include "::error::"
    End

    It '[Error] T-VEN-VAF-22: rejects dollar sign in command name'
      When call validate_app_format "\$malicious|App"
      The status should be failure
      The line 1 of output should start with "ERROR:"
      The line 1 of output should include "metacharacters"
      The stderr should include "::error::"
    End

    It '[Error] T-VEN-VAF-23: rejects backtick in command name'
      When call validate_app_format "\`malicious\`|App"
      The status should be failure
      The line 1 of output should start with "ERROR:"
      The line 1 of output should include "metacharacters"
      The stderr should include "::error::"
    End

    It '[Error] T-VEN-VAF-24: rejects parentheses in command name'
      When call validate_app_format "git()|App"
      The status should be failure
      The line 1 of output should start with "ERROR:"
      The line 1 of output should include "metacharacters"
      The stderr should include "::error::"
    End

    It '[Error] T-VEN-VAF-25: rejects space in command name'
      When call validate_app_format "git pull|App"
      The status should be failure
      The line 1 of output should start with "ERROR:"
      The line 1 of output should include "metacharacters"
      The stderr should include "::error::"
    End

    It '[Normal] T-VEN-VAF-26: allows hyphens in command name'
      When call validate_app_format "node-gyp|Node GYP"
      The status should be success
      The line 1 of output should start with "SUCCESS:"
    End

    It '[Normal] T-VEN-VAF-27: allows underscores in command name'
      When call validate_app_format "my_command|My Command"
      The status should be success
      The line 1 of output should start with "SUCCESS:"
    End

    It '[Normal] T-VEN-VAF-28: allows forward slashes in absolute paths'
      When call validate_app_format "/usr/local/bin/gh|GitHub CLI"
      The status should be success
      The line 1 of output should start with "SUCCESS:"
    End
  End

  Context 'control characters in cmd'
    It '[Error] T-VEN-VAF-29: rejects cmd with newline character'
      When call validate_app_format "$(printf 'git\nmalicious')|App||"
      The status should be failure
      The line 1 of output should start with "ERROR:"
      The line 1 of output should include "Invalid command name contains control characters"
      The stderr should include "Invalid command name"
      The stderr should include "contains control characters"
    End

    It '[Error] T-VEN-VAF-30: rejects cmd with carriage return'
      When call validate_app_format "$(printf 'git\rmalicious')|App||"
      The status should be failure
      The line 1 of output should start with "ERROR:"
      The line 1 of output should include "Invalid command name contains control characters"
      The stderr should include "Invalid command name"
      The stderr should include "contains control characters"
    End

    It '[Error] T-VEN-VAF-31: rejects cmd with tab character'
      When call validate_app_format "$(printf 'git\tmalicious')|App||"
      The status should be failure
      The line 1 of output should start with "ERROR:"
      The line 1 of output should include "Invalid command name contains control characters"
      The stderr should include "Invalid command name"
      The stderr should include "contains control characters"
    End
  End

  Context 'control characters in app_name'
    It '[Error] T-VEN-VAF-32: rejects app_name with newline character'
      When call validate_app_format "git|$(printf 'App\nName')||"
      The status should be failure
      The line 1 of output should start with "ERROR:"
      The line 1 of output should include "Invalid app name contains control characters"
      The stderr should include "Invalid app_name"
      The stderr should include "contains control characters"
    End

    It '[Error] T-VEN-VAF-33: rejects app_name with carriage return'
      When call validate_app_format "git|$(printf 'App\rName')||"
      The status should be failure
      The line 1 of output should start with "ERROR:"
      The line 1 of output should include "Invalid app name contains control characters"
      The stderr should include "Invalid app_name"
      The stderr should include "contains control characters"
    End

    It '[Error] T-VEN-VAF-34: rejects app_name with tab character'
      When call validate_app_format "git|$(printf 'App\tName')||"
      The status should be failure
      The line 1 of output should start with "ERROR:"
      The line 1 of output should include "Invalid app name contains control characters"
      The stderr should include "Invalid app_name"
      The stderr should include "contains control characters"
    End
  End

  Context 'error message clarity'
    It '[Error] T-VEN-VAF-35: distinguishes cmd vs app_name in error messages'
      When call validate_app_format "$(printf 'bad\ncmd')|GoodApp||"
      The status should be failure
      The line 1 of output should start with "ERROR:"
      The line 1 of output should include "Invalid command name contains control characters"
      The stderr should include "command name"
      The stderr should not include "app_name"
    End

    It '[Error] T-VEN-VAF-36: reports malicious input context'
      When call validate_app_format "git|$(printf 'Bad\nApp')||"
      The status should be failure
      The line 1 of output should start with "ERROR:"
      The line 1 of output should include "Invalid app name contains control characters"
      The stderr should include "malicious input or data corruption"
    End
  End
End
