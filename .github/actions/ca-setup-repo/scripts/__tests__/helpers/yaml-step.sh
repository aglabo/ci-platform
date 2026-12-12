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
#
# Every reader and mutant runs one shared gawk walker (_YS_WALK_AWK) and then
# looks up what it needs in the walker's arrays in its own END block.
#
# Readers:  ys_step_value (step key), ys_step_has_key (step key exists, also
#           with an empty value), ys_step_env (env var), ys_step_run (run:)
# Mutants:  ys_mutant_add_key, ys_mutant_set_env, ys_mutant_del_env,
#           ys_mutant_reindent (between ys_mutant_setup / ys_mutant_teardown)

# Temp dir of mutated copies (set by ys_mutant_setup)
YS_MUT_DIR=''

# The walker: reads the runs steps once into associative arrays, keyed by the
# step number s (1, 2, ...) and a path:
#   <key>       a direct key of the step (name, if, run, env, ...)
#   env.<VAR>   a direct child of the step's env: mapping (any <key>.<child>)
#   run.body    the body of a block scalar run: (| or >), its lines joined by
#               newlines with the body indentation removed (blank lines dropped)
# Arrays:
#   val[s, path]  value, verbatim with trailing spaces removed
#   at[s, path]   line number;  ind[s, path]  indentation (column of the key)
#   name[s]       step name, quotes removed (name: may stand anywhere)
# ys_step(want) returns the number of the only step named want (0: none, or
# more than one step has that name).
# The gawk source is literal: $0, $1, ... are awk fields, not shell ones
# shellcheck disable=SC2016
_YS_WALK_AWK='
  # Store a direct key or direct child of the current step
  function ys_put(path, v, c) {
    if (path == "") return
    val[steps, path] = v; at[steps, path] = NR; ind[steps, path] = c
    if (path == "name") name[steps] = gensub(/["\047]/, "", "g", v)
  }

  # A key line: column c (after "- " for an item), item 1 for a "- " item
  function ys_key(c, item, k, v,   path) {
    blk = 1e9
    if (item && c <= col) { col = c; steps++ }
    # A step key; kid is the column of its direct children (-1: none yet)
    if (c == col) { parent = k; kid = -1; path = k }
    if (c > col && kid < 0) kid = c
    if (c == kid) path = parent "." k
    if (v ~ /^[|>][-+]?$/) {
      blk = c; body_col = -1; body_path = path ".body"
      val[steps, body_path] = sep[steps, body_path] = ""
    }
    ys_put(path, v, c)
  }

  # A body line of the open block scalar; n is its indentation
  function ys_body(n) {
    if (body_col < 0) body_col = n
    val[steps, body_path] = val[steps, body_path] sep[steps, body_path] substr($0, body_col + 1)
    sep[steps, body_path] = "\n"
  }

  # The number of the only step named want (0: none, or more than one)
  function ys_step(want,   s, hit) {
    for (s = steps; s > 0; s--) {
      if (name[s] != want) continue
      if (hit) return 0
      hit = s
    }
    return hit + 0
  }

  # col: column of the step keys, blk: column of the open block scalar key
  # (1e9: none yet)
  BEGIN { blk = col = 1e9; kid = -1 }
  /^[^ #]/ { in_runs = /^runs:/; blk = 1e9; next }
  !in_runs || /^ *$/ { next }
  # A body line is deeper than its block scalar key
  match($0, /^ */, sp) && length(sp[0]) > blk { ys_body(length(sp[0])); next }
  # m[1] indent, m[2] "- " of an item, m[3] key, m[4] value
  !match($0, /^( *)(- +)?([[:alnum:]_-]+):[ ]*(.*[^ ])?/, m) { blk = 1e9; next }
  { ys_key(length(m[1] m[2]), m[2] != "", m[3], m[4]) }
'

##
# Print the value of the first path in the list that the named step has.
# Shared by the readers.
# @arg $1 name — step name (e.g. checkout-info)
# @arg $2 yml — path of the YAML file
# @arg $3 paths — space-separated walker paths, tried in order (e.g. run.body run)
# @stdout the value (blank when the step has none of the paths)
# @return 0 on success, 1 when the file does not exist or not exactly one step
#   has that name
_ys_lookup() {
  [ -f "$2" ] || return 1
  gawk -v want="$1" -v paths="$3" -e "$_YS_WALK_AWK" -e '
    END {
      s = ys_step(want); n = split(paths, p, " ")
      for (i = 1; i < n && !((s, p[i]) in val); i++) ;
      if (val[s, p[i]] != "") print val[s, p[i]]
      exit !s
    }
  ' "$2"
}

##
# Print the value of a key of the runs step whose `name:` equals the given
# step name, kept verbatim with trailing spaces removed. Only the step's own
# keys count, not nested ones (env:, with:, ...).
# @arg $1 key — step key (e.g. if, continue-on-error)
# @arg $2 name — step name (e.g. checkout-info)
# @arg $3 yml — path of the YAML file
# @stdout the value (blank when the step has no such key)
# @return 0 on success, 1 when the file does not exist or not exactly one step
#   has that name
ys_step_value() {
  _ys_lookup "$2" "$3" "$1"
}

##
# Tell whether the runs step whose `name:` equals the given step name has the
# given key, also when its value is empty (ys_step_value prints nothing both
# for an absent key and for a bare `key:` line). Only the step's own keys
# count, not nested ones (env:, with:, ...).
# @arg $1 key — a plain step key (e.g. continue-on-error), matched literally; a dotted
#   key such as env.VAR would reach the walker's nested paths
# @arg $2 name — step name (e.g. checkout-info)
# @arg $3 yml — path of the YAML file
# @return 0 when the step has the key, 1 when it has not, the file does not
#   exist, or not exactly one step has that name
ys_step_has_key() {
  [ -f "$3" ] || return 1
  gawk -v want="$2" -v key="$1" -e "$_YS_WALK_AWK" -e '
    END { s = ys_step(want); exit !(s && ((s, key) in at)) }
  ' "$3"
}

##
# Print the value of an env var of the runs step whose `name:` equals the
# given step name, kept verbatim with trailing spaces removed. Only the direct
# children of the step's `env:` mapping count, not the step's own keys.
# @arg $1 var — env var name (e.g. REF)
# @arg $2 name — step name (e.g. verify-and-add-path)
# @arg $3 yml — path of the YAML file
# @stdout the value (blank when the step has no such env var)
# @return 0 on success, 1 when the file does not exist or not exactly one step
#   has that name
ys_step_env() {
  _ys_lookup "$2" "$3" "env.$1"
}

##
# Print the `run:` command of the runs step whose `name:` equals the given
# step name. An inline value is printed verbatim with trailing spaces removed;
# for a block scalar (`run: |`) the body lines are printed with their common
# indentation removed (blank lines are dropped).
# @arg $1 name — step name (e.g. verify-and-add-path)
# @arg $2 yml — path of the YAML file
# @stdout the command (blank when the step has no run:)
# @return 0 on success, 1 when the file does not exist or not exactly one step
#   has that name
ys_step_run() {
  _ys_lookup "$1" "$2" 'run.body run'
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
# `<key>: <value>` inserted right after the `name: <name>` line of the step,
# at the step's key indentation.
# Requires: ys_mutant_setup was called.
# @arg $1 key — step key (e.g. if)
# @arg $2 name — step name (e.g. checkout-info)
# @arg $3 value — value, written verbatim
# @arg $4 yml — path of the source YAML file
# @stdout the path of the mutated copy
# @return 0 on success, 1 when not exactly one step has that name or the
#   copy cannot be written
ys_mutant_add_key() {
  YS_VALUE="$3" gawk -v key="$1" -v want="$2" -e "$_YS_WALK_AWK" -e '
    END {
      s = ys_step(want); n = at[s, "name"]
      if (!n) exit 1
      while ((getline line < FILENAME) > 0) {
        print line
        if (++i == n) printf "%*s%s: %s\n", ind[s, "name"], "", key, ENVIRON["YS_VALUE"]
      }
    }
  ' "$4" > "${YS_MUT_DIR}/mutant.yml" || return 1
  echo "${YS_MUT_DIR}/mutant.yml"
}

##
# Write a copy of the YAML file into the temp dir with the env var `<var>` of
# the named step replaced or removed. Only a direct child of the step's `env:`
# mapping is changed.
# Shared by ys_mutant_set_env and ys_mutant_del_env.
# Requires: ys_mutant_setup was called.
# @arg $1 op — set (replace the value) or del (remove the line)
# @arg $2 var — env var name (e.g. REF)
# @arg $3 name — step name (e.g. verify-and-add-path)
# @arg $4 value — new value for set, written verbatim (ignored for del)
# @arg $5 yml — path of the source YAML file
# @stdout the path of the mutated copy
# @return 0 on success, 1 when not exactly one step has that name, the step
#   has no such env var, or the copy cannot be written
_ys_mutant_env() {
  YS_VALUE="$4" gawk -v op="$1" -v key="$2" -v want="$3" -e "$_YS_WALK_AWK" -e '
    END {
      s = ys_step(want); n = at[s, "env." key]
      if (!n) exit 1
      while ((getline line < FILENAME) > 0) {
        if (++i != n) print line
        else if (op == "set") printf "%*s%s: %s\n", ind[s, "env." key], "", key, ENVIRON["YS_VALUE"]
      }
    }
  ' "$5" > "${YS_MUT_DIR}/mutant.yml" || return 1
  echo "${YS_MUT_DIR}/mutant.yml"
}

##
# Write a copy of the YAML file into the temp dir with the value of the env
# var `<var>` of the named step replaced (see _ys_mutant_env).
# Requires: ys_mutant_setup was called.
# @arg $1 var — env var name (e.g. REF)
# @arg $2 name — step name (e.g. verify-and-add-path)
# @arg $3 value — new value, written verbatim
# @arg $4 yml — path of the source YAML file
# @stdout the path of the mutated copy
# @return 0 on success, 1 when not exactly one step has that name, the step
#   has no such env var, or the copy cannot be written
ys_mutant_set_env() {
  _ys_mutant_env set "$1" "$2" "$3" "$4"
}

##
# Write a copy of the YAML file into the temp dir without the `<var>:` line
# of the named step's `env:` (see _ys_mutant_env).
# Requires: ys_mutant_setup was called.
# @arg $1 var — env var name (e.g. SKIP_REPO)
# @arg $2 name — step name (e.g. verify-and-add-path)
# @arg $3 yml — path of the source YAML file
# @stdout the path of the mutated copy
# @return 0 on success, 1 when not exactly one step has that name, the step
#   has no such env var, or the copy cannot be written
ys_mutant_del_env() {
  _ys_mutant_env del "$1" "$2" '' "$3"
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
