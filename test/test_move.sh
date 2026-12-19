#!/usr/bin/env bats

load helper

@test "renames a note" {
  note foo.md "alpha"

  run_stdin $'renamed.md\n' "${NT}" move --all -- foo
  [ ! -e "${NT_DIR}/foo.md" ]
  [ -f "${NT_DIR}/renamed.md" ]
  [ "$(cat "${NT_DIR}/renamed.md")" = "alpha" ]
}

@test "resolves relative names next to the current note" {
  note sub/c.md "deep"

  run_stdin $'renamed.md\n' "${NT}" move --all -- c.md
  [ ! -e "${NT_DIR}/sub/c.md" ]
  [ -f "${NT_DIR}/sub/renamed.md" ]
  [ ! -e "${NT_DIR}/renamed.md" ]
}

@test "moves notes into a book with --to" {
  note foo.md "alpha"

  run_stdin $'bar.md\n' "${NT}" move --all --to @target -- foo
  [ ! -e "${NT_DIR}/foo.md" ]
  [ -f "${NT_DIR}/target/bar.md" ]
  [ "$(cat "${NT_DIR}/target/bar.md")" = "alpha" ]
}

@test "creates the target book when needed" {
  note foo.md "alpha"

  run_stdin $'foo.md\n' "${NT}" move --all --to @target -- foo
  [ -d "${NT_DIR}/target" ]
  [ -f "${NT_DIR}/target/foo.md" ]
}

@test "treats an empty filename as a no-op" {
  note a.md "alpha"

  run_stdin $'\n' "${NT}" move --all -- a.md
  [ -f "${NT_DIR}/a.md" ]
  [ "$(cat "${NT_DIR}/a.md")" = "alpha" ]
}

@test "treats --raw with an empty filename as a no-op" {
  note a.md "alpha"

  run_stdin $'\n' "${NT}" move --all --raw -- a.md
  [ -f "${NT_DIR}/a.md" ]
  [ ! -e "${NT_DIR}/.md" ]
}

@test "treats an unchanged destination as a no-op" {
  note a.md "alpha"

  run_stdin $'a.md\n' "${NT}" move --all -- a.md
  [ -f "${NT_DIR}/a.md" ]
  [ "$(cat "${NT_DIR}/a.md")" = "alpha" ]
}

@test "renames a note with --raw" {
  note foo.md "alpha"

  run_stdin $'renamed.md\n' "${NT}" move --all --raw -- foo
  [ ! -e "${NT_DIR}/foo.md" ]
  [ -f "${NT_DIR}/renamed.md" ]
}

@test "filters notes with an expression and @book" {
  note book/one.md "book"
  note book/two.md "other"
  note root.md "root"

  run_stdin $'renamed.md\n' "${NT}" move --all @book -- one
  [ ! -e "${NT_DIR}/book/one.md" ]
  [ -f "${NT_DIR}/book/renamed.md" ]
  [ -f "${NT_DIR}/book/two.md" ]
  [ -f "${NT_DIR}/root.md" ]
}

@test "inverts the filter with --no-match" {
  note foo.md "foo"
  note bar.md "bar"

  run_stdin $'moved.md\n' "${NT}" move --all --no-match -- foo
  [ -f "${NT_DIR}/foo.md" ]
  [ ! -e "${NT_DIR}/bar.md" ]
  [ -f "${NT_DIR}/moved.md" ]
}

@test "includes hidden notes with --hidden" {
  note a.md "visible"
  note .hidden.md "hidden"

  run_stdin $'renamed.md\n' "${NT}" move --all --hidden -- hidden
  [ -f "${NT_DIR}/a.md" ]
  [ ! -e "${NT_DIR}/.hidden.md" ]
  [ -f "${NT_DIR}/renamed.md" ]
}

@test "returns an error for an invalid book name" {
  note a.md "alpha"

  run -1 "${NT}" move --all --to @ -- a.md
  [ "${output}" = "nt: invalid book name: @" ]
}

@test "picks notes with fzf and shows a preview by default" {
  fake_fzf
  note a.md "alpha"
  note b.md "beta"

  run_stdin $'renamed.md\n' env PATH="${BIN_DIR}:${PATH}" \
    FZF_ARGS_LOG="${TMP_DIR}/fzf_args" \
    FZF_INPUT_LOG="${TMP_DIR}/fzf_input" \
    FZF_PICK="b.md" \
    "${NT}" move
  [ -f "${NT_DIR}/a.md" ]
  [ ! -e "${NT_DIR}/b.md" ]
  [ -f "${NT_DIR}/renamed.md" ]
  grep -qx -- '--preview' "${TMP_DIR}/fzf_args"
}
