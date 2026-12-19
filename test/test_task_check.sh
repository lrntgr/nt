#!/usr/bin/env bats

load helper

@test "reports valid task headers as ok" {
  task a.md OPENED 50

  run -0 "${NT}" task check --all
  [ "${output}" = "a.md: ok" ]
}

@test "reports missing YAML headers as KO" {
  note task/bad.md "body"

  run -1 "${NT}" task check --all
  [[ "${output}" == *"bad.md: KO"* ]]
  [[ "${output}" == *"nt: bad.md: missing YAML header"* ]]
}

@test "reports missing mandatory fields as KO" {
  note task/bad.md $'---\npriority: 50\n---\nbody'

  run -1 "${NT}" task check --all
  [[ "${output}" == *"bad.md: KO"* ]]
  [[ "${output}" == *"nt: bad.md: missing status"* ]]
}

@test "reports unterminated headers as KO" {
  note task/bad.md $'---\nstatus: OPENED\npriority: 50\nbody'

  run -1 "${NT}" task check --all
  [[ "${output}" == *"bad.md: KO"* ]]
  [[ "${output}" == *"nt: bad.md: unterminated YAML header"* ]]
}

@test "fixes missing headers with --fix" {
  note task/bad.md "body"

  run -0 "${NT}" task check --all --fix
  [ "${output}" = "bad.md: ok" ]
  [ "$(cat "${NT_DIR}/task/bad.md")" = "$(printf '%s\n' '---' 'status: OPENED' 'priority: 50' '---' 'body')" ]
}

@test "fixes missing mandatory fields with --fix" {
  note task/bad.md $'---\nstatus: OPENED\n---\nbody'

  run -0 "${NT}" task check --all --fix
  [ "${output}" = "bad.md: ok" ]
  [ "$(cat "${NT_DIR}/task/bad.md")" = "$(printf '%s\n' '---' 'status: OPENED' 'priority: 50' '---' 'body')" ]
}

@test "fixes missing closing delimiters with --fix" {
  note task/bad.md $'---\nstatus: OPENED\nbody'

  run -0 "${NT}" task check --all --fix
  [ "${output}" = "bad.md: ok" ]
  [ "$(cat "${NT_DIR}/task/bad.md")" = "$(printf '%s\n' '---' 'status: OPENED' 'priority: 50' '---' 'body')" ]
}

@test "excludes CLOSED tasks by default" {
  task open.md OPENED 50
  note task/bad.md $'---\nstatus: CLOSED\n---\nbody'

  run -0 "${NT}" task check --all
  [ "${output}" = "open.md: ok" ]

  run -1 "${NT}" task check --all --closed
  [[ "${output}" == *"open.md: ok"* ]]
  [[ "${output}" == *"bad.md: KO"* ]]
}

@test "filters tasks with an expression" {
  task foo.md OPENED 50
  note task/bar.md "bad"

  run -0 "${NT}" task check --all -- foo
  [ "${output}" = "foo.md: ok" ]
}
