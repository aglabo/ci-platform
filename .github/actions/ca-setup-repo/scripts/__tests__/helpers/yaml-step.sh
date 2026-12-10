#!/usr/bin/env bash
# src: .github/actions/ca-setup-repo/scripts/__tests__/helpers/yaml-step.sh
# @(#) : static readers and mutated copies of action.yml steps for tests
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash
# shellcheck disable=SC1107

# Usage (ShellSpec):
#   Include "${SHELLSPEC_PROJECT_ROOT}/.github/actions/ca-setup-repo/scripts/__tests__/helpers/yaml-step.sh"
#   BeforeEach 'ys_mutant_setup'
#   AfterEach 'ys_mutant_teardown'
#
# The YAML is read as text with GNU awk (gawk), never executed. Steps are the
# `- ` items of the runs section; their indentation is taken from the first
# item, so any consistent indentation works. Mutated copies are written to a
# temp dir (YS_MUT_DIR); the source file is never changed.

# Temp dir of mutated copies (set by ys_mutant_setup)
YS_MUT_DIR=''

##
# Print the value of a key of the runs step whose `name:` equals the given
# step name, kept verbatim with trailing spaces removed. Only the step's own
# keys count, not nested ones (env:, with:, ...).
# @arg $1 key — step key (e.g. if, continue-on-error)
# @arg $2 name — step name (e.g. checkout-info)
# @arg $3 yml — path of the YAML file
# @stdout the value (blank when the step has no such key)
# @return 0 on success, 1 when the file does not exist or no step has that name
ys_step_value() {
  [ -f "$3" ] || return 1
  gawk -v key="$1" -v want="$2" '
    # End the current step: print its value when it is the wanted one
    function flush() {
      if (name == want) { found = 1; if (val != "") print val }
      name = val = ""
    }
    /^[^ #]/ { flush(); in_runs = /^runs:/; col = -1; next }
    # m[1] indent, m[2] "- " of a step item, m[3] key, m[4] value
    !in_runs || !match($0, /^( *)(- +)?([[:alnum:]_-]+):[ ]*(.*[^ ])?/, m) { next }
    { c = length(m[1] m[2]) }
    m[2] != "" && (col < 0 || c == col) { flush(); col = c }
    c != col { next }
    m[3] == "name" { name = gensub(/["\047]/, "", "g", m[4]) }
    m[3] == key { val = m[4] }
    END { flush(); exit !found }
  ' "$3"
}

##
# Create a temp dir for mutated copies.
# @return 0 on success, 1 when the dir cannot be created
ys_mutant_setup() {
  YS_MUT_DIR=$(mktemp -d) || return 1
}

##
# Remove the temp dir of mutated copies.
# @return 0 on success
ys_mutant_teardown() {
  [ -n "$YS_MUT_DIR" ] && rm -rf "$YS_MUT_DIR"
  YS_MUT_DIR=''
}

##
# Write a copy of the YAML file into the temp dir with the line
# `<key>: <value>` inserted right after `- name: <name>`, at the step's key
# indentation.
# Requires: ys_mutant_setup was called.
# @arg $1 key — step key (e.g. if)
# @arg $2 name — step name (e.g. checkout-info)
# @arg $3 value — value, written verbatim
# @arg $4 yml — path of the source YAML file
# @stdout the path of the mutated copy
# @return 0 on success, 1 when the copy cannot be written
ys_mutant_add_key() {
  YS_VALUE="$3" gawk -v key="$1" -v name="$2" '
    1
    match($0, /^( *)- +name: *(.*[^ ])/, m) && m[2] == name {
      print m[1] "  " key ": " ENVIRON["YS_VALUE"]
    }
  ' "$4" > "${YS_MUT_DIR}/mutant.yml" || return 1
  echo "${YS_MUT_DIR}/mutant.yml"
}

##
# Write a copy of the YAML file into the temp dir with every line of the runs
# section indented by two more spaces. The YAML structure does not change.
# Requires: ys_mutant_setup was called.
# @arg $1 yml — path of the source YAML file
# @stdout the path of the re-indented copy
# @return 0 on success, 1 when the copy cannot be written
ys_mutant_reindent() {
  gawk '
    /^[^ #]/ { in_runs = /^runs:/ }
    in_runs && /^ / { $0 = "  " $0 }
    1
  ' "$1" > "${YS_MUT_DIR}/reindented.yml" || return 1
  echo "${YS_MUT_DIR}/reindented.yml"
}
