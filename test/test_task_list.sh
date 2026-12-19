#!/usr/bin/env bats

load helper

normalize_table() {
  printf '%s\n' "${output}" | sed 's/  */ /g; s/ $//'
}

@test "shows a task table with tags ordered by priority" {
  task a.md OPENED 50 "foo,bar"
  task b.md OPENED 70 "baz"
  task c.md CLOSED 90 "old"

  run -0 "${NT}" task list
  [ "$(normalize_table)" = "$(printf '%s\n' 'TASK STATUS PRIORITY TAGS' 'b.md OPENED 70 baz' 'a.md OPENED 50 foo,bar')" ]
}

@test "shows tags from YAML lists" {
  note task/b.md $'---\nstatus: OPENED\npriority: 50\ntags:\n  - baz\n  - qux\n---\nbody'

  run -0 "${NT}" task list
  [ "$(normalize_table)" = "$(printf '%s\n' 'TASK STATUS PRIORITY TAGS' 'b.md OPENED 50 baz,qux')" ]
}

@test "orders OPENED before CLOSED then by priority and filename" {
  task z.md OPENED 50
  task a.md OPENED 50
  task c.md CLOSED 99

  run -0 "${NT}" task list --closed
  [ "$(normalize_table)" = "$(printf '%s\n' 'TASK STATUS PRIORITY TAGS' 'a.md OPENED 50' 'z.md OPENED 50' 'c.md CLOSED 99')" ]
}

@test "excludes CLOSED tasks unless requested" {
  task open.md OPENED 50
  task done.md CLOSED 50

  run -0 "${NT}" task list --no-table
  [ "${output}" = "open.md" ]

  run -0 "${NT}" task list --no-table --closed
  [ "${output}" = "$(printf '%s\n' open.md done.md)" ]

  run -0 "${NT}" task list --no-table --only-closed
  [ "${output}" = "done.md" ]
}

@test "prints plain paths with --no-table" {
  task a.md OPENED 50
  task b.md OPENED 70

  run -0 "${NT}" task list --no-table
  [ "${output}" = "$(printf '%s\n' b.md a.md)" ]
}

@test "forwards --absolute to --no-table output" {
  task a.md OPENED 50
  task b.md OPENED 70

  run -0 "${NT}" task list --no-table --absolute
  [ "${output}" = "$(printf '%s\n' "${NT_DIR}/task/b.md" "${NT_DIR}/task/a.md")" ]
}

@test "filters tasks with an expression and --no-match" {
  task foo.md
  task bar.md

  run -0 "${NT}" task list --no-table -- foo
  [ "${output}" = "foo.md" ]

  run -0 "${NT}" task list --no-table --no-match -- foo
  [ "${output}" = "bar.md" ]
}

@test "includes hidden tasks with --hidden" {
  task a.md
  task .hidden.md
  task hidden.md

  run -0 "${NT}" task list --no-table --hidden -- hidden
  [ "${output}" = "$(printf '%s\n' .hidden.md hidden.md)" ]
}

@test "defaults to list when nt task has no sub-command" {
  task a.md

  run -0 "${NT}" task
  [ "$(normalize_table)" = "$(printf '%s\n' 'TASK STATUS PRIORITY TAGS' 'a.md OPENED 50')" ]
}

@test "lists nothing when there are no tasks" {
  run -0 "${NT}" task list
  [ -z "${output}" ]
}
