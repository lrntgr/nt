#!/usr/bin/env bats

load helper

@test "adds a tag to all selected tasks" {
  task a.md OPENED 50

  run -0 "${NT}" task tag --all +foo
  [ "${output}" = "a.md: tags foo" ]
  grep -qx 'tags: foo' "${NT_DIR}/task/a.md"
}

@test "adds and removes tags" {
  task a.md OPENED 50 "foo,baz"

  run -0 "${NT}" task tag --all +bar -foo
  [ "${output}" = "a.md: tags baz,bar" ]
  grep -qx 'tags: baz,bar' "${NT_DIR}/task/a.md"
}

@test "does not duplicate existing tags or fail on missing removals" {
  task a.md OPENED 50 "foo"

  run -0 "${NT}" task tag --all +foo -missing
  [ "${output}" = "a.md: tags foo" ]
  grep -qx 'tags: foo' "${NT_DIR}/task/a.md"
}

@test "updates YAML list tags by normalizing them inline" {
  note task/b.md $'---\nstatus: OPENED\npriority: 50\ntags:\n  - baz\n  - qux\n---\nbody'

  run -0 "${NT}" task tag --all +new
  [ "${output}" = "b.md: tags baz,qux,new" ]
  grep -qx 'tags: baz,qux,new' "${NT_DIR}/task/b.md"
  ! grep -q '^  - ' "${NT_DIR}/task/b.md"
}

@test "excludes CLOSED tasks by default" {
  task open.md OPENED 50
  task done.md CLOSED 50

  run -0 "${NT}" task tag --all +foo
  [ "${output}" = "open.md: tags foo" ]
  grep -qx 'tags: foo' "${NT_DIR}/task/open.md"
  grep -qx 'tags:' "${NT_DIR}/task/done.md"

  run -0 "${NT}" task tag --all --only-closed +bar
  [ "${output}" = "done.md: tags bar" ]
  grep -qx 'tags: bar' "${NT_DIR}/task/done.md"
}

@test "filters tasks with an expression" {
  task foo.md OPENED 50
  task bar.md OPENED 50

  run -0 "${NT}" task tag --all +x foo
  [ "${output}" = "foo.md: tags x" ]
  grep -qx 'tags: x' "${NT_DIR}/task/foo.md"
  grep -qx 'tags:' "${NT_DIR}/task/bar.md"
}

@test "picks tasks from table rows with fzf" {
  fake_fzf
  task a.md OPENED 50
  task b.md OPENED 70

  run -0 env PATH="${BIN_DIR}:${PATH}" \
    FZF_ARGS_LOG="${TMP_DIR}/fzf_args" \
    FZF_INPUT_LOG="${TMP_DIR}/fzf_input" \
    FZF_PICK="b.md" \
    "${NT}" task tag +x
  [ "${output}" = "b.md: tags x" ]
  grep -qx 'tags: x' "${NT_DIR}/task/b.md"
  grep -qx 'tags:' "${NT_DIR}/task/a.md"
  [ "$(sed 's/  */ /g; s/ $//' "${TMP_DIR}/fzf_input")" = "$(printf '%s\n' 'b.md OPENED 70' 'a.md OPENED 50')" ]
  grep -qx -- '--preview' "${TMP_DIR}/fzf_args"
}

@test "supports single-letter tags" {
  task a.md OPENED 50

  run -0 "${NT}" task tag --all +x -q
  [ "${output}" = "a.md: tags x" ]
  grep -qx 'tags: x' "${NT_DIR}/task/a.md"
}

@test "returns an error when no tag operation is given" {
  task a.md

  run -1 "${NT}" task tag --all
  [ "${output}" = "nt: no tag operation given" ]
}

@test "returns an error for an invalid tag operation" {
  task a.md

  run -1 "${NT}" task tag --all +
  [ "${output}" = "nt: invalid tag operation: +" ]
}
