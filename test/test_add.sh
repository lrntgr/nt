#!/usr/bin/env bats

load helper

@test "creates a note from filename words joined with underscores" {
  run -0 "${NT}" add --no-edit foo bar toto
  [ -f "${NT_DIR}/foo_bar_toto.md" ]
}

@test "creates a note without the .md suffix with --no-markdown" {
  run -0 "${NT}" add --no-edit --no-markdown foo bar
  [ -f "${NT_DIR}/foo_bar" ]
  [ ! -e "${NT_DIR}/foo_bar.md" ]
}

@test "supports short flags -E and -M" {
  run -0 "${NT}" add -E -M foo bar
  [ -f "${NT_DIR}/foo_bar" ]
  [ ! -e "${NT_DIR}/foo_bar.md" ]
}

@test "creates a note in a book with @book" {
  run -0 "${NT}" add --no-edit @bar abc
  [ -f "${NT_DIR}/bar/abc.md" ]
}

@test "accepts arguments after --" {
  run -0 "${NT}" add --no-edit -- super nickel
  [ -f "${NT_DIR}/super_nickel.md" ]
}

@test "uses a UTC timestamp when no name is given" {
  run -0 "${NT}" add --no-edit
  local -a files=("${NT_DIR}"/*.md)
  [ "${#files[@]}" -eq 1 ]
  [[ "${files[0]##*/}" =~ ^[0-9]{8}_[0-9]{6}\.md$ ]]
}

@test "does not open the editor with --no-edit" {
  fake_editor
  run -0 env -u VISUAL EDITOR="${BIN_DIR}/editor" "${NT}" add --no-edit foo
  [ -f "${NT_DIR}/foo.md" ]
  [ ! -e "${EDITOR_ARGS_LOG}" ]
}

@test "creates a note without an editor when --no-edit is given" {
  run -0 env -u VISUAL -u EDITOR "${NT}" add --no-edit foo
  [ -f "${NT_DIR}/foo.md" ]
}

@test "opens the editor on the created note" {
  fake_editor
  run -0 env -u VISUAL EDITOR="${BIN_DIR}/editor" EDITOR_WRITE="edited" \
    "${NT}" add foo
  [ "$(cat "${EDITOR_ARGS_LOG}")" = "CALL ${NT_DIR}/foo.md" ]
  [ "$(cat "${NT_DIR}/foo.md")" = "edited" ]
}

@test "supports the new alias" {
  run -0 "${NT}" new --no-edit foo
  [ -f "${NT_DIR}/foo.md" ]
}

@test "returns an error for an invalid book name" {
  run -1 "${NT}" add --no-edit @
  [ "${output}" = "nt: invalid book name: @" ]
}
