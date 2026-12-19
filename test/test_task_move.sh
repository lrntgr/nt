#!/usr/bin/env bats

load helper

@test "renames a task" {
  task foo.md OPENED 50 "foo" "body"

  run_stdin $'renamed.md\n' "${NT}" task move --all -- foo
  [ ! -e "${NT_DIR}/task/foo.md" ]
  [ -f "${NT_DIR}/task/renamed.md" ]
  grep -qx 'status: OPENED' "${NT_DIR}/task/renamed.md"
  grep -qx 'body' "${NT_DIR}/task/renamed.md"
}

@test "resolves relative names next to the current task" {
  task sub/c.md

  run_stdin $'renamed.md\n' "${NT}" task move --all -- c.md
  [ ! -e "${NT_DIR}/task/sub/c.md" ]
  [ -f "${NT_DIR}/task/sub/renamed.md" ]
  [ ! -e "${NT_DIR}/task/renamed.md" ]
}

@test "moves tasks into a book with --to" {
  task foo.md OPENED 50 "foo" "body"

  run_stdin $'bar.md\n' "${NT}" task move --all --to @archive -- foo
  [ ! -e "${NT_DIR}/task/foo.md" ]
  [ -f "${NT_DIR}/archive/bar.md" ]
  grep -qx 'body' "${NT_DIR}/archive/bar.md"
}

@test "excludes CLOSED tasks by default and includes them with --closed" {
  task open.md OPENED 50
  task done.md CLOSED 50

  run_stdin $'moved-open.md\n' "${NT}" task move --all -- open
  [ -f "${NT_DIR}/task/moved-open.md" ]
  [ -f "${NT_DIR}/task/done.md" ]

  run_stdin $'moved-done.md\n' "${NT}" task move --all --closed -- done
  [ -f "${NT_DIR}/task/moved-done.md" ]
  [ ! -e "${NT_DIR}/task/done.md" ]
}

@test "inverts the filter with --no-match" {
  task foo.md
  task bar.md

  run_stdin $'renamed.md\n' "${NT}" task move --all --no-match -- foo
  [ -f "${NT_DIR}/task/foo.md" ]
  [ ! -e "${NT_DIR}/task/bar.md" ]
  [ -f "${NT_DIR}/task/renamed.md" ]
}

@test "treats an empty filename as a no-op" {
  task a.md

  run_stdin $'\n' "${NT}" task move --all --raw -- a.md
  [ -f "${NT_DIR}/task/a.md" ]
}

@test "returns an error for an invalid book name" {
  task a.md

  run -1 "${NT}" task move --all --to @ -- a.md
  [ "${output}" = "nt: invalid book name: @" ]
}

@test "picks tasks from table rows with fzf" {
  fake_fzf
  task a.md OPENED 50
  task b.md OPENED 70

  run_stdin $'renamed.md\n' env PATH="${BIN_DIR}:${PATH}" \
    FZF_ARGS_LOG="${TMP_DIR}/fzf_args" \
    FZF_INPUT_LOG="${TMP_DIR}/fzf_input" \
    FZF_PICK="b.md" \
    "${NT}" task move
  [ -f "${NT_DIR}/task/a.md" ]
  [ ! -e "${NT_DIR}/task/b.md" ]
  [ -f "${NT_DIR}/task/renamed.md" ]
  [ "$(sed 's/  */ /g; s/ $//' "${TMP_DIR}/fzf_input")" = "$(printf '%s\n' 'b.md OPENED 70' 'a.md OPENED 50')" ]
  grep -qx -- '--preview' "${TMP_DIR}/fzf_args"
}
