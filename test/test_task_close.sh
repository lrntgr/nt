#!/usr/bin/env bats

load helper

@test "closes tasks with --yes" {
  task a.md OPENED 50

  run -0 "${NT}" task close --all --yes
  [ "${output}" = "a.md: closed" ]
  grep -qx 'status: CLOSED' "${NT_DIR}/task/a.md"
}

@test "asks for confirmation before closing" {
  task a.md OPENED 50

  run_stdin $'n\n' "${NT}" task close --all
  grep -qx 'status: OPENED' "${NT_DIR}/task/a.md"

  run_stdin $'y\n' "${NT}" task close --all
  grep -qx 'status: CLOSED' "${NT_DIR}/task/a.md"
}

@test "asks for confirmation for each task" {
  task a.md OPENED 50
  task b.md OPENED 50

  run_stdin $'y\nn\n' "${NT}" task close --all
  grep -qx 'status: CLOSED' "${NT_DIR}/task/a.md"
  grep -qx 'status: OPENED' "${NT_DIR}/task/b.md"
}

@test "excludes already CLOSED tasks" {
  task open.md OPENED 50
  task done.md CLOSED 50

  run -0 "${NT}" task close --all --yes
  [ "${output}" = "open.md: closed" ]
  grep -qx 'status: CLOSED' "${NT_DIR}/task/open.md"
  grep -qx 'status: CLOSED' "${NT_DIR}/task/done.md"
}

@test "filters tasks with an expression" {
  task foo.md OPENED 50
  task bar.md OPENED 50

  run -0 "${NT}" task close --all --yes -- foo
  [ "${output}" = "foo.md: closed" ]
  grep -qx 'status: CLOSED' "${NT_DIR}/task/foo.md"
  grep -qx 'status: OPENED' "${NT_DIR}/task/bar.md"
}

@test "picks from plain paths with fzf" {
  fake_fzf
  task a.md OPENED 50
  task b.md OPENED 70

  run -0 env PATH="${BIN_DIR}:${PATH}" \
    FZF_ARGS_LOG="${TMP_DIR}/fzf_args" \
    FZF_INPUT_LOG="${TMP_DIR}/fzf_input" \
    FZF_PICK="b.md" \
    "${NT}" task close --yes
  [ "${output}" = "b.md: closed" ]
  grep -qx 'status: CLOSED' "${NT_DIR}/task/b.md"
  grep -qx 'status: OPENED' "${NT_DIR}/task/a.md"
  [ "$(cat "${TMP_DIR}/fzf_input")" = "$(printf '%s\n' b.md a.md)" ]
}
