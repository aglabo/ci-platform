#!/usr/bin/env bash
# src: ./.github/actions/ca-validate-environment/scripts/__tests__/is-safe-regex.spec.sh
# @(#) : ShellSpec tests for is_safe_regex function
#
# Copyright (c) 2026 Furukawa Atsushi <atsushifx@gmail.com>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellspec sh=bash

Describe 'T-VEN-ISR: is_safe_regex()'
  SCRIPT_PATH="${SHELLSPEC_PROJECT_ROOT}/.github/actions/ca-validate-environment/scripts/validate-apps.sh"
  export GITHUB_OUTPUT="/dev/null"
  Include "$SCRIPT_PATH"

  Context 'valid regex patterns - returns success'
    It '[Normal] T-VEN-ISR-01: accepts alphanumeric pattern'
      When call is_safe_regex "version"
      The status should be success
    End

    It '[Normal] T-VEN-ISR-02: accepts version pattern with brackets'
      When call is_safe_regex "[0-9.]+"
      The status should be success
    End

    It '[Normal] T-VEN-ISR-03: accepts capture group pattern with space'
      When call is_safe_regex "version ([0-9]+)"
      The status should be success
    End

    It '[Normal] T-VEN-ISR-04: accepts pattern with hyphen and brackets'
      When call is_safe_regex "[0-9]+-[a-z]+"
      The status should be success
    End
  End

  Context 'empty pattern - returns exit code 1'
    It '[Edge] T-VEN-ISR-05: returns exit code 1 for empty string'
      When call is_safe_regex ""
      The status should equal 1
    End

    It '[Edge] T-VEN-ISR-06: returns exit code 1 for whitespace-only string'
      When call is_safe_regex "   "
      The status should equal 1
    End
  End

  Context 'control characters - returns exit code 2'
    It '[Error] T-VEN-ISR-07: rejects tab character'
      When call is_safe_regex $'test\tpattern'
      The status should equal 2
    End

    It '[Error] T-VEN-ISR-08: rejects newline character'
      When call is_safe_regex $'test\npattern'
      The status should equal 2
    End
  End

  Context 'dangerous metacharacters - returns exit code 3'
    It '[Error] T-VEN-ISR-09: rejects semicolon (command separator)'
      When call is_safe_regex "test;cmd"
      The status should equal 3
    End

    It '[Error] T-VEN-ISR-10: rejects pipe character'
      When call is_safe_regex "test|cmd"
      The status should equal 3
    End

    It '[Error] T-VEN-ISR-11: rejects ampersand (background/AND operator)'
      When call is_safe_regex "test&cmd"
      The status should equal 3
    End

    It '[Error] T-VEN-ISR-12: rejects backslash (escape injection)'
      When call is_safe_regex 'test\pattern'
      The status should equal 3
    End

    It '[Error] T-VEN-ISR-13: rejects greater-than sign (redirect)'
      When call is_safe_regex "test>output"
      The status should equal 3
    End

    It '[Error] T-VEN-ISR-14: rejects single quote'
      When call is_safe_regex "test'quoted'"
      The status should equal 3
    End

    It '[Error] T-VEN-ISR-15: rejects double quote'
      When call is_safe_regex 'test"quoted"'
      The status should equal 3
    End

    It '[Error] T-VEN-ISR-16: rejects brace expansion'
      When call is_safe_regex "test{a,b}"
      The status should equal 3
    End

    It '[Error] T-VEN-ISR-17: rejects backslash-n (backslash is dangerous metacharacter)'
      When call is_safe_regex 'test\npattern'
      The status should equal 3
    End

  End

  Context 'shell injection patterns - returns exit code 4'
    It '[Error] T-VEN-ISR-18: rejects dollar sign (variable expansion)'
      When call is_safe_regex 'test$var'
      The status should equal 4
    End

    It '[Error] T-VEN-ISR-19: rejects backtick (command substitution)'
      When call is_safe_regex 'test`cmd`'
      The status should equal 4
    End

    It '[Error] T-VEN-ISR-20: rejects command substitution $(...)'
      When call is_safe_regex 'test$(cmd)'
      The status should equal 4
    End

    It '[Error] T-VEN-ISR-21: rejects hash character (comment)'
      When call is_safe_regex "test#pattern"
      The status should equal 4
    End

    It '[Error] T-VEN-ISR-22: rejects exclamation mark (history expansion)'
      When call is_safe_regex "test!history"
      The status should equal 4
    End

    It '[Error] T-VEN-ISR-23: rejects forward slash (potential path injection)'
      When call is_safe_regex "a/b"
      The status should equal 4
    End
  End
End
