#!/usr/bin/env bats

load helper

@test "shows a task with --all --no-bat" {
  task a.md OPENED 50 "foo" "body"

  run -0 "${NT}" task show --all --no-bat
  [ "${output}" = "$(cat "${NT_DIR}/task/a.md")" ]
}

@test "filters tasks with an expression" {
  task foo.md OPENED 50 "" "foo body"
  task bar.md OPENED 50 "" "bar body"

  run -0 "${NT}" task show --all --no-bat -- foo
  [ "${output}" = "$(cat "${NT_DIR}/task/foo.md")" ]
}

@test "excludes CLOSED tasks by default and selects them with --only-closed" {
  task open.md OPENED 50 "" "open body"
  task done.md CLOSED 50 "" "done body"

  run -0 "${NT}" task show --all --no-bat
  [ "${output}" = "$(cat "${NT_DIR}/task/open.md")" ]

  run -0 "${NT}" task show --all --no-bat --only-closed
  [ "${output}" = "$(cat "${NT_DIR}/task/done.md")" ]
}

@test "forwards --absolute and --enclose to show" {
  task a.md OPENED 50 "" "body"

  run -0 "${NT}" task show --all --no-bat --enclose --absolute
  local path="${NT_DIR}/task/a.md"
  local expected
  expected="$(printf '=== %s ===\n' "${path}"; cat "${path}"; printf '%s\n' '===')"
  [ "${output}" = "${expected}" ]
}

@test "fzf preview omits metadata by default" {
  fake_fzf
  task a.md OPENED 50 "" "a body"
  task b.md OPENED 70 "bar" "b body"

  run -0 env PATH="${BIN_DIR}:${PATH}" \
    FZF_ARGS_LOG="${TMP_DIR}/fzf_args" \
    FZF_INPUT_LOG="${TMP_DIR}/fzf_input" \
    FZF_PREVIEW_LOG="${TMP_DIR}/fzf_preview" \
    FZF_RUN_PREVIEW=1 \
    FZF_PICK="b.md" \
    "${NT}" task show --no-bat
  [ "${output}" = "$(cat "${NT_DIR}/task/b.md")" ]
  [ "$(cat "${TMP_DIR}/fzf_preview")" = "b body" ]
  [ "$(sed 's/  */ /g; s/ $//' "${TMP_DIR}/fzf_input")" = "$(printf '%s\n' 'b.md OPENED 70 bar' 'a.md OPENED 50')" ]
}

@test "fzf preview includes metadata with --preview-metadata" {
  fake_fzf
  task a.md OPENED 50 "" "a body"
  task b.md OPENED 70 "bar" "b body"

  run -0 env PATH="${BIN_DIR}:${PATH}" \
    FZF_ARGS_LOG="${TMP_DIR}/fzf_args" \
    FZF_INPUT_LOG="${TMP_DIR}/fzf_input" \
    FZF_PREVIEW_LOG="${TMP_DIR}/fzf_preview" \
    FZF_RUN_PREVIEW=1 \
    FZF_PICK="b.md" \
    "${NT}" task show --no-bat --preview-metadata
  [ "$(cat "${TMP_DIR}/fzf_preview")" = "$(cat "${NT_DIR}/task/b.md")" ]
}

@test "disables the fzf preview with --no-preview" {
  fake_fzf
  task a.md OPENED 50
  task b.md OPENED 70

  run -0 env PATH="${BIN_DIR}:${PATH}" \
    FZF_ARGS_LOG="${TMP_DIR}/fzf_args" \
    FZF_INPUT_LOG="${TMP_DIR}/fzf_input" \
    FZF_PICK="a.md" \
    "${NT}" task show --no-bat --no-preview
  [ "${output}" = "$(cat "${NT_DIR}/task/a.md")" ]
  ! grep -qx -- '--preview' "${TMP_DIR}/fzf_args"
}
