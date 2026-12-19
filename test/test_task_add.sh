#!/usr/bin/env bats

load helper

@test "creates a task with default metadata with --no-date" {
  run -0 "${NT}" task add --no-edit --no-date foo bar
  [ -f "${NT_DIR}/task/foo_bar.md" ]
  [ "$(cat "${NT_DIR}/task/foo_bar.md")" = "$(printf '%s\n' '---' 'status: OPENED' 'priority: 50' 'tags:' '---')" ]
}

@test "prefixes named tasks with a UTC timestamp" {
  run -0 "${NT}" task add --no-edit foo bar
  local -a files=("${NT_DIR}/task"/*.md)
  [ "${#files[@]}" -eq 1 ]
  [[ "${files[0]##*/}" =~ ^[0-9]{8}_[0-9]{6}_foo_bar\.md$ ]]
}

@test "uses a UTC timestamp when no name is given" {
  run -0 "${NT}" task add --no-edit
  local -a files=("${NT_DIR}/task"/*.md)
  [ "${#files[@]}" -eq 1 ]
  [[ "${files[0]##*/}" =~ ^[0-9]{8}_[0-9]{6}\.md$ ]]
  [ "$(head -n 2 "${files[0]}")" = "$(printf '%s\n' '---' 'status: OPENED')" ]
}

@test "does not open the editor with --no-edit" {
  fake_editor
  run -0 env -u VISUAL EDITOR="${BIN_DIR}/editor" "${NT}" task add --no-edit --no-date foo
  [ -f "${NT_DIR}/task/foo.md" ]
  [ ! -e "${EDITOR_ARGS_LOG}" ]
}

@test "creates a task without an editor when --no-edit is given" {
  run -0 env -u VISUAL -u EDITOR "${NT}" task add --no-edit --no-date foo
  [ -f "${NT_DIR}/task/foo.md" ]
}

@test "opens the editor on the created task" {
  fake_editor
  run -0 env -u VISUAL EDITOR="${BIN_DIR}/editor" EDITOR_WRITE="edited" \
    "${NT}" task add --no-date foo
  [ "$(cat "${EDITOR_ARGS_LOG}")" = "CALL ${NT_DIR}/task/foo.md" ]
  [[ "$(cat "${NT_DIR}/task/foo.md")" == *"edited"* ]]
}

@test "supports the new alias" {
  run -0 "${NT}" task new --no-edit --no-date foo
  [ -f "${NT_DIR}/task/foo.md" ]
}

@test "creates the task book directory automatically" {
  [ ! -d "${NT_DIR}/task" ]
  run -0 "${NT}" task add --no-edit --no-date foo
  [ -d "${NT_DIR}/task" ]
}
