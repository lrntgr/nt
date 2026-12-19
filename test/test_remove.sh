#!/usr/bin/env bats

load helper

@test "removes a note and saves it to the backup directory" {
  note a.md "alpha"

  run -0 "${NT}" remove --all --yes
  [ ! -e "${NT_DIR}/a.md" ]
  [ -f "${TMPDIR}/nt/a.md" ]
  [ "$(cat "${TMPDIR}/nt/a.md")" = "alpha" ]
  [ "${output}" = "Removed notes saved to ${TMPDIR}/nt" ]
}

@test "preserves nested paths in the backup directory" {
  note sub/deep.md "deep"

  run -0 "${NT}" remove --all --yes --quiet
  [ ! -e "${NT_DIR}/sub/deep.md" ]
  [ -f "${TMPDIR}/nt/sub/deep.md" ]
  [ "$(cat "${TMPDIR}/nt/sub/deep.md")" = "deep" ]
  [ -z "${output}" ]
}

@test "asks for confirmation before removing" {
  note a.md "alpha"

  run_stdin $'n\n' "${NT}" remove --all --quiet
  [ -f "${NT_DIR}/a.md" ]
  [ ! -e "${TMPDIR}/nt/a.md" ]
}

@test "removes the note when confirmation is given" {
  note a.md "alpha"

  run_stdin $'y\n' "${NT}" remove --all --quiet
  [ ! -e "${NT_DIR}/a.md" ]
  [ -f "${TMPDIR}/nt/a.md" ]
}

@test "asks for confirmation for each picked note" {
  note a.md "alpha"
  note b.md "beta"

  run_stdin $'y\nn\n' "${NT}" remove --all --quiet
  [ ! -e "${NT_DIR}/a.md" ]
  [ -f "${NT_DIR}/b.md" ]
  [ -f "${TMPDIR}/nt/a.md" ]
  [ ! -e "${TMPDIR}/nt/b.md" ]
}

@test "filters notes with an expression after --" {
  note foo.md "foo"
  note bar.md "bar"

  run -0 "${NT}" remove --all --yes --quiet -- foo
  [ ! -e "${NT_DIR}/foo.md" ]
  [ -f "${NT_DIR}/bar.md" ]
  [ -f "${TMPDIR}/nt/foo.md" ]
  [ ! -e "${TMPDIR}/nt/bar.md" ]
}

@test "targets a book directory with @book" {
  note book/a.md "book"
  note root.md "root"

  run -0 "${NT}" remove --all --yes --quiet @book
  [ ! -e "${NT_DIR}/book/a.md" ]
  [ -f "${NT_DIR}/root.md" ]
  [ -f "${TMPDIR}/nt/book/a.md" ]
}

@test "inverts the filter with --no-match" {
  note foo.md "foo"
  note bar.md "bar"

  run -0 "${NT}" remove --all --yes --quiet --no-match -- foo
  [ -f "${NT_DIR}/foo.md" ]
  [ ! -e "${NT_DIR}/bar.md" ]
  [ -f "${TMPDIR}/nt/bar.md" ]
}

@test "picks notes with fzf and shows a preview by default" {
  fake_fzf
  note a.md "alpha"
  note b.md "beta"

  run -0 env PATH="${BIN_DIR}:${PATH}" \
    FZF_ARGS_LOG="${TMP_DIR}/fzf_args" \
    FZF_INPUT_LOG="${TMP_DIR}/fzf_input" \
    FZF_PICK="b.md" \
    "${NT}" remove --yes --quiet
  [ -f "${NT_DIR}/a.md" ]
  [ ! -e "${NT_DIR}/b.md" ]
  [ -f "${TMPDIR}/nt/b.md" ]
  grep -qx -- '--preview' "${TMP_DIR}/fzf_args"
}
