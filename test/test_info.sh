#!/usr/bin/env bats

load helper

@test "prints the resolved notes directory and counts including hidden notes and all tasks" {
  note a.md
  note .hidden.md
  note sub/b.md
  task open.md OPENED 50
  task done.md CLOSED 50

  run -0 "${NT}" info
  [ "${output}" = "$(printf '%s\n' "NT_DIR: ${NT_DIR}" "Notes: 5" "Tasks: 2")" ]
}

@test "prints zero counts in an empty directory" {
  run -0 "${NT}" info
  [ "${output}" = "$(printf '%s\n' "NT_DIR: ${NT_DIR}" "Notes: 0" "Tasks: 0")" ]
}

@test "supports the i alias" {
  note a.md

  run -0 "${NT}" i
  [ "${output}" = "$(printf '%s\n' "NT_DIR: ${NT_DIR}" "Notes: 1" "Tasks: 0")" ]
}

@test "counts hidden task files" {
  task .hidden.md OPENED 50

  run -0 "${NT}" info
  [ "${output}" = "$(printf '%s\n' "NT_DIR: ${NT_DIR}" "Notes: 1" "Tasks: 1")" ]
}
