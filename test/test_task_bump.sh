#!/usr/bin/env bats

load helper

@test "raises priority by 10 by default" {
  task a.md OPENED 50 "foo"

  run -0 "${NT}" task bump --all
  [ "${output}" = "a.md: bumped to 60" ]
  grep -qx 'priority: 60' "${NT_DIR}/task/a.md"
  grep -qx 'status: OPENED' "${NT_DIR}/task/a.md"
  grep -qx 'tags: foo' "${NT_DIR}/task/a.md"
}

@test "accepts positive and negative amounts" {
  task a.md OPENED 50

  run -0 "${NT}" task bump --all 15
  [ "${output}" = "a.md: bumped to 65" ]
  grep -qx 'priority: 65' "${NT_DIR}/task/a.md"

  run -0 "${NT}" task bump --all -- -20
  [ "${output}" = "a.md: bumped to 45" ]
  grep -qx 'priority: 45' "${NT_DIR}/task/a.md"
}

@test "filters tasks with an expression" {
  task foo.md OPENED 50
  task bar.md OPENED 50

  run -0 "${NT}" task bump --all 5 foo
  [ "${output}" = "foo.md: bumped to 55" ]
  grep -qx 'priority: 55' "${NT_DIR}/task/foo.md"
  grep -qx 'priority: 50' "${NT_DIR}/task/bar.md"
}

@test "excludes CLOSED tasks unless requested" {
  task open.md OPENED 50
  task done.md CLOSED 50

  run -0 "${NT}" task bump --all
  [ "${output}" = "open.md: bumped to 60" ]
  grep -qx 'priority: 50' "${NT_DIR}/task/done.md"

  run -0 "${NT}" task bump --all --closed --only-closed 5
  [ "${output}" = "done.md: bumped to 55" ]
  grep -qx 'priority: 55' "${NT_DIR}/task/done.md"
}

@test "bumps all selected tasks" {
  task a.md OPENED 50
  task b.md OPENED 50

  run -0 "${NT}" task bump --all
  [ "${output}" = "$(printf '%s\n' 'a.md: bumped to 60' 'b.md: bumped to 60')" ]
}

@test "picks tasks from table rows with fzf" {
  fake_fzf
  task a.md OPENED 50
  task b.md OPENED 70

  run -0 env PATH="${BIN_DIR}:${PATH}" \
    FZF_ARGS_LOG="${TMP_DIR}/fzf_args" \
    FZF_INPUT_LOG="${TMP_DIR}/fzf_input" \
    FZF_PICK="b.md" \
    "${NT}" task bump 5
  [ "${output}" = "b.md: bumped to 75" ]
  grep -qx 'priority: 75' "${NT_DIR}/task/b.md"
  grep -qx 'priority: 50' "${NT_DIR}/task/a.md"
  [ "$(sed 's/  */ /g; s/ $//' "${TMP_DIR}/fzf_input")" = "$(printf '%s\n' 'b.md OPENED 70' 'a.md OPENED 50')" ]
  grep -qx -- '--preview' "${TMP_DIR}/fzf_args"
}
