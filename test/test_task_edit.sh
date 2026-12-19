#!/usr/bin/env bats

load helper

@test "edits an open task with EDITOR" {
  fake_editor
  task a.md

  run -0 env -u VISUAL EDITOR="${BIN_DIR}/editor" "${NT}" task edit --all
  [ "$(cat "${EDITOR_ARGS_LOG}")" = "CALL ${NT_DIR}/task/a.md" ]
}

@test "excludes CLOSED tasks by default" {
  fake_editor
  task open.md OPENED 50
  task done.md CLOSED 50

  run -0 env -u VISUAL EDITOR="${BIN_DIR}/editor" "${NT}" task edit --all
  [ "$(cat "${EDITOR_ARGS_LOG}")" = "CALL ${NT_DIR}/task/open.md" ]
}

@test "includes CLOSED tasks with --closed and selects them with --only-closed" {
  fake_editor
  task open.md OPENED 50
  task done.md CLOSED 50

  run -0 env -u VISUAL EDITOR="${BIN_DIR}/editor" "${NT}" task edit --all --closed
  [ "$(cat "${EDITOR_ARGS_LOG}")" = "$(printf '%s\n' "CALL ${NT_DIR}/task/open.md" "CALL ${NT_DIR}/task/done.md")" ]

  rm -f "${EDITOR_ARGS_LOG}"
  run -0 env -u VISUAL EDITOR="${BIN_DIR}/editor" "${NT}" task edit --all --only-closed
  [ "$(cat "${EDITOR_ARGS_LOG}")" = "CALL ${NT_DIR}/task/done.md" ]
}

@test "opens all tasks at once with --batch" {
  fake_editor
  task a.md
  task b.md

  run -0 env -u VISUAL EDITOR="${BIN_DIR}/editor" "${NT}" task edit --all --batch
  [ "$(cat "${EDITOR_ARGS_LOG}")" = "CALL ${NT_DIR}/task/a.md ${NT_DIR}/task/b.md" ]
}

@test "filters tasks with an expression and --no-match" {
  fake_editor
  task foo.md
  task bar.md

  run -0 env -u VISUAL EDITOR="${BIN_DIR}/editor" "${NT}" task edit --all -- foo
  [ "$(cat "${EDITOR_ARGS_LOG}")" = "CALL ${NT_DIR}/task/foo.md" ]

  rm -f "${EDITOR_ARGS_LOG}"
  run -0 env -u VISUAL EDITOR="${BIN_DIR}/editor" "${NT}" task edit --all --no-match -- foo
  [ "$(cat "${EDITOR_ARGS_LOG}")" = "CALL ${NT_DIR}/task/bar.md" ]
}

@test "selects from task table rows by default" {
  fake_fzf
  fake_editor
  task a.md OPENED 50 "foo"
  task b.md OPENED 70 "bar"

  run -0 env -u VISUAL EDITOR="${BIN_DIR}/editor" \
    PATH="${BIN_DIR}:${PATH}" \
    FZF_ARGS_LOG="${TMP_DIR}/fzf_args" \
    FZF_INPUT_LOG="${TMP_DIR}/fzf_input" \
    FZF_PICK="b.md" \
    "${NT}" task edit
  [ "$(cat "${EDITOR_ARGS_LOG}")" = "CALL ${NT_DIR}/task/b.md" ]
  [ "$(sed 's/  */ /g; s/ $//' "${TMP_DIR}/fzf_input")" = "$(printf '%s\n' 'b.md OPENED 70 bar' 'a.md OPENED 50 foo')" ]
  grep -qx -- '--preview' "${TMP_DIR}/fzf_args"
}

@test "selects from plain paths with --no-table" {
  fake_fzf
  fake_editor
  task a.md
  task b.md

  run -0 env -u VISUAL EDITOR="${BIN_DIR}/editor" \
    PATH="${BIN_DIR}:${PATH}" \
    FZF_ARGS_LOG="${TMP_DIR}/fzf_args" \
    FZF_INPUT_LOG="${TMP_DIR}/fzf_input" \
    FZF_PICK="b.md" \
    "${NT}" task edit --no-table
  [ "$(cat "${EDITOR_ARGS_LOG}")" = "CALL ${NT_DIR}/task/b.md" ]
  [ "$(cat "${TMP_DIR}/fzf_input")" = "$(printf '%s\n' a.md b.md)" ]
}

@test "skips fzf with --all" {
  fake_fzf
  fake_editor
  task a.md
  task b.md

  run -0 env -u VISUAL EDITOR="${BIN_DIR}/editor" \
    PATH="${BIN_DIR}:${PATH}" \
    FZF_ARGS_LOG="${TMP_DIR}/fzf_args" \
    FZF_INPUT_LOG="${TMP_DIR}/fzf_input" \
    "${NT}" task edit --all
  [ "$(cat "${EDITOR_ARGS_LOG}")" = "$(printf '%s\n' "CALL ${NT_DIR}/task/a.md" "CALL ${NT_DIR}/task/b.md")" ]
  [ ! -e "${TMP_DIR}/fzf_args" ]
}
