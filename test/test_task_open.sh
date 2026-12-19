#!/usr/bin/env bats

load helper

@test "opens CLOSED tasks" {
  task done.md CLOSED 50

  run -0 "${NT}" task open --all
  [ "${output}" = "done.md: opened" ]
  grep -qx 'status: OPENED' "${NT_DIR}/task/done.md"
}

@test "ignores tasks that are already OPENED" {
  task open.md OPENED 50
  task done.md CLOSED 50

  run -0 "${NT}" task open --all
  [ "${output}" = "done.md: opened" ]
  grep -qx 'status: OPENED' "${NT_DIR}/task/open.md"
  grep -qx 'status: OPENED' "${NT_DIR}/task/done.md"
}

@test "filters tasks with an expression" {
  task foo.md CLOSED 50
  task bar.md CLOSED 50

  run -0 "${NT}" task open --all -- foo
  [ "${output}" = "foo.md: opened" ]
  grep -qx 'status: OPENED' "${NT_DIR}/task/foo.md"
  grep -qx 'status: CLOSED' "${NT_DIR}/task/bar.md"
}

@test "inverts the filter with --no-match" {
  task foo.md CLOSED 50
  task bar.md CLOSED 50

  run -0 "${NT}" task open --all --no-match -- foo
  [ "${output}" = "bar.md: opened" ]
  grep -qx 'status: CLOSED' "${NT_DIR}/task/foo.md"
  grep -qx 'status: OPENED' "${NT_DIR}/task/bar.md"
}

@test "picks from CLOSED plain paths with fzf" {
  fake_fzf
  task open.md OPENED 50
  task done1.md CLOSED 50
  task done2.md CLOSED 50

  run -0 env PATH="${BIN_DIR}:${PATH}" \
    FZF_ARGS_LOG="${TMP_DIR}/fzf_args" \
    FZF_INPUT_LOG="${TMP_DIR}/fzf_input" \
    FZF_PICK="done2.md" \
    "${NT}" task open
  [ "${output}" = "done2.md: opened" ]
  grep -qx 'status: OPENED' "${NT_DIR}/task/done2.md"
  grep -qx 'status: CLOSED' "${NT_DIR}/task/done1.md"
  [ "$(cat "${TMP_DIR}/fzf_input")" = "$(printf '%s\n' done1.md done2.md)" ]
}

@test "includes hidden CLOSED tasks with --hidden" {
  task .hidden.md CLOSED 50

  run -0 "${NT}" task open --all --hidden -- hidden
  [ "${output}" = ".hidden.md: opened" ]
  grep -qx 'status: OPENED' "${NT_DIR}/task/.hidden.md"
}
