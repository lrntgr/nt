#!/usr/bin/env bats

load helper

@test "edits a single note with EDITOR" {
  fake_editor
  note a.md "alpha"

  run -0 env -u VISUAL EDITOR="${BIN_DIR}/editor" "${NT}" edit --all
  [ "$(cat "${EDITOR_ARGS_LOG}")" = "CALL ${NT_DIR}/a.md" ]
}

@test "edits multiple notes one at a time by default" {
  fake_editor
  note a.md "alpha"
  note b.md "beta"

  run -0 env -u VISUAL EDITOR="${BIN_DIR}/editor" "${NT}" edit --all
  [ "$(cat "${EDITOR_ARGS_LOG}")" = "$(printf '%s\n' "CALL ${NT_DIR}/a.md" "CALL ${NT_DIR}/b.md")" ]
}

@test "opens all notes at once with --batch" {
  fake_editor
  note a.md "alpha"
  note b.md "beta"

  run -0 env -u VISUAL EDITOR="${BIN_DIR}/editor" "${NT}" edit --all --batch
  [ "$(cat "${EDITOR_ARGS_LOG}")" = "CALL ${NT_DIR}/a.md ${NT_DIR}/b.md" ]
}

@test "prefers VISUAL over EDITOR" {
  fake_editor visual
  fake_editor editor
  note a.md "alpha"

  run -0 env VISUAL="${BIN_DIR}/visual" EDITOR="${BIN_DIR}/editor" "${NT}" edit --all
  [ "$(cat "${EDITOR_ARGS_LOG}")" = "CALL ${NT_DIR}/a.md" ]
}

@test "returns an error when VISUAL and EDITOR are unset" {
  note a.md "alpha"

  run -1 env -u VISUAL -u EDITOR "${NT}" edit --all
  [ "${output}" = "nt: VISUAL or EDITOR is not set" ]
}

@test "filters notes with an expression after --" {
  fake_editor
  note foo.md "foo"
  note bar.md "bar"

  run -0 env -u VISUAL EDITOR="${BIN_DIR}/editor" "${NT}" edit --all -- foo
  [ "$(cat "${EDITOR_ARGS_LOG}")" = "CALL ${NT_DIR}/foo.md" ]
}

@test "targets a book directory with @book" {
  fake_editor
  note book/one.md "book note"
  note root.md "root note"

  run -0 env -u VISUAL EDITOR="${BIN_DIR}/editor" "${NT}" edit --all @book
  [ "$(cat "${EDITOR_ARGS_LOG}")" = "CALL ${NT_DIR}/book/one.md" ]
}

@test "inverts the filter with --no-match" {
  fake_editor
  note foo.md "foo"
  note bar.md "bar"

  run -0 env -u VISUAL EDITOR="${BIN_DIR}/editor" "${NT}" edit --all --no-match -- foo
  [ "$(cat "${EDITOR_ARGS_LOG}")" = "CALL ${NT_DIR}/bar.md" ]
}

@test "includes hidden notes with --hidden" {
  fake_editor
  note a.md "visible"
  note .hidden.md "hidden"

  run -0 env -u VISUAL EDITOR="${BIN_DIR}/editor" "${NT}" edit --all --hidden -- hidden
  [ "$(cat "${EDITOR_ARGS_LOG}")" = "CALL ${NT_DIR}/.hidden.md" ]
}

@test "picks notes with fzf and shows a preview by default" {
  fake_fzf
  fake_editor
  note a.md "alpha"
  note b.md "beta"

  run -0 env -u VISUAL EDITOR="${BIN_DIR}/editor" \
    PATH="${BIN_DIR}:${PATH}" \
    FZF_ARGS_LOG="${TMP_DIR}/fzf_args" \
    FZF_INPUT_LOG="${TMP_DIR}/fzf_input" \
    FZF_PICK="b.md" \
    "${NT}" edit
  [ "$(cat "${EDITOR_ARGS_LOG}")" = "CALL ${NT_DIR}/b.md" ]
  grep -qx -- '--preview' "${TMP_DIR}/fzf_args"
}

@test "disables the fzf preview with --no-preview" {
  fake_fzf
  fake_editor
  note a.md "alpha"
  note b.md "beta"

  run -0 env -u VISUAL EDITOR="${BIN_DIR}/editor" \
    PATH="${BIN_DIR}:${PATH}" \
    FZF_ARGS_LOG="${TMP_DIR}/fzf_args" \
    FZF_INPUT_LOG="${TMP_DIR}/fzf_input" \
    FZF_PICK="a.md" \
    "${NT}" edit --no-preview
  [ "$(cat "${EDITOR_ARGS_LOG}")" = "CALL ${NT_DIR}/a.md" ]
  ! grep -qx -- '--preview' "${TMP_DIR}/fzf_args"
}

@test "skips fzf with --all" {
  fake_fzf
  fake_editor
  note a.md "alpha"
  note b.md "beta"

  run -0 env -u VISUAL EDITOR="${BIN_DIR}/editor" \
    PATH="${BIN_DIR}:${PATH}" \
    FZF_ARGS_LOG="${TMP_DIR}/fzf_args" \
    FZF_INPUT_LOG="${TMP_DIR}/fzf_input" \
    "${NT}" edit --all
  [ "$(cat "${EDITOR_ARGS_LOG}")" = "$(printf '%s\n' "CALL ${NT_DIR}/a.md" "CALL ${NT_DIR}/b.md")" ]
  [ ! -e "${TMP_DIR}/fzf_args" ]
}
