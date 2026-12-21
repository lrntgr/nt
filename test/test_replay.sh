#!/usr/bin/env bats

load helper

@test "replays notes picked with fzf without re-picking" {
  fake_fzf
  task a.md OPENED 50 "" "a body"
  task b.md OPENED 70 "" "b body"

  run -0 env PATH="${BIN_DIR}:${PATH}" \
    FZF_ARGS_LOG="${TMP_DIR}/fzf_args" \
    FZF_INPUT_LOG="${TMP_DIR}/fzf_input" \
    FZF_PICK="b.md" \
    "${NT}" task show --no-bat
  [ "${output}" = "$(cat "${NT_DIR}/task/b.md")" ]

  rm -f "${BIN_DIR}/fzf"
  run -0 "${NT}" task bump 5 --replay
  [ "${output}" = "b.md: bumped to 75" ]
  grep -qx 'priority: 75' "${NT_DIR}/task/b.md"
  grep -qx 'priority: 50' "${NT_DIR}/task/a.md"
}

@test "replay bypasses filtering and @book targeting" {
  note book/a.md "alpha"
  note book/b.md "beta"

  run -0 "${NT}" show --all --no-bat @book -- a.md
  [ "${output}" = "alpha" ]

  run -0 "${NT}" show --replay --no-bat -- b.md
  [ "${output}" = "alpha" ]
}

@test "list --replay prints only the replayed notes" {
  note a.md "alpha"
  note b.md "beta"

  run -0 "${NT}" show --all --no-bat -- a.md
  run -0 "${NT}" list --replay
  [ "${output}" = "a.md" ]
}

@test "task list --replay keeps picked CLOSED tasks" {
  task open.md OPENED 50
  task done.md CLOSED 50

  run -0 "${NT}" task show --all --no-bat --closed -- done.md
  run -0 "${NT}" task list --replay --no-table
  [ "${output}" = "done.md" ]
}

@test "updates replay state after moving a note" {
  note foo.md "alpha"

  run -0 "${NT}" show --all --no-bat -- foo.md
  run -0 "${NT}" move --replay -- foo.md <<<"renamed.md"
  [ -f "${NT_DIR}/renamed.md" ]

  run -0 "${NT}" show --replay --no-bat
  [ "${output}" = "alpha" ]
}

@test "updates replay state after removing a note" {
  note a.md "alpha"
  note b.md "beta"

  run -0 "${NT}" show --all --no-bat -- a.md
  run -0 "${NT}" remove --replay --yes --quiet
  [ ! -e "${NT_DIR}/a.md" ]
  [ -f "${NT_DIR}/b.md" ]

  run -0 "${NT}" show --replay --no-bat
  [ -z "${output}" ]
}

@test "isolates replay state between bash processes" {
  note a.md "alpha"
  note b.md "beta"
  local ready_a="${TMP_DIR}/ready_a"
  local ready_b="${TMP_DIR}/ready_b"
  local out_a="${TMP_DIR}/out_a"
  local out_b="${TMP_DIR}/out_b"

  env NT="${NT}" READY_A="${ready_a}" READY_B="${ready_b}" OUT_A="${out_a}" \
    bash -c '
      "${NT}" show --all --no-bat -- a.md >/dev/null
      touch "${READY_A}"
      while [ ! -e "${READY_B}" ]; do sleep 0.01; done
      "${NT}" show --replay --no-bat >"${OUT_A}"
    ' &
  local pid_a=$!
  env NT="${NT}" READY_A="${ready_a}" READY_B="${ready_b}" OUT_B="${out_b}" \
    bash -c '
      "${NT}" show --all --no-bat -- b.md >/dev/null
      touch "${READY_B}"
      while [ ! -e "${READY_A}" ]; do sleep 0.01; done
      "${NT}" show --replay --no-bat >"${OUT_B}"
    ' &
  local pid_b=$!
  wait "${pid_a}"
  wait "${pid_b}"

  [ "$(cat "${out_a}")" = "alpha" ]
  [ "$(cat "${out_b}")" = "beta" ]
}
