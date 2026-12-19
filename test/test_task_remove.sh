#!/usr/bin/env bats

load helper

@test "removes a task and saves it to the backup directory" {
  task a.md OPENED 50 "" "body"

  run -0 "${NT}" task remove --all --yes
  [ ! -e "${NT_DIR}/task/a.md" ]
  [ -f "${TMPDIR}/nt/task/a.md" ]
  [ "${output}" = "Removed notes saved to ${TMPDIR}/nt" ]
}

@test "suppresses output with --quiet" {
  task a.md OPENED 50

  run -0 "${NT}" task remove --all --yes --quiet
  [ -z "${output}" ]
  [ ! -e "${NT_DIR}/task/a.md" ]
  [ -f "${TMPDIR}/nt/task/a.md" ]
}

@test "asks for confirmation before removing" {
  task a.md OPENED 50

  run_stdin $'n\n' "${NT}" task remove --all --quiet
  [ -f "${NT_DIR}/task/a.md" ]
  [ ! -e "${TMPDIR}/nt/task/a.md" ]
}

@test "asks for confirmation for each task" {
  task a.md OPENED 50
  task b.md OPENED 50

  run_stdin $'y\nn\n' "${NT}" task remove --all --quiet
  [ ! -e "${NT_DIR}/task/a.md" ]
  [ -f "${NT_DIR}/task/b.md" ]
  [ -f "${TMPDIR}/nt/task/a.md" ]
  [ ! -e "${TMPDIR}/nt/task/b.md" ]
}

@test "excludes CLOSED tasks by default" {
  task open.md OPENED 50
  task done.md CLOSED 50

  run -0 "${NT}" task remove --all --yes --quiet
  [ ! -e "${NT_DIR}/task/open.md" ]
  [ -f "${NT_DIR}/task/done.md" ]
  [ -f "${TMPDIR}/nt/task/open.md" ]
  [ ! -e "${TMPDIR}/nt/task/done.md" ]

  run -0 "${NT}" task remove --all --yes --quiet --closed
  [ ! -e "${NT_DIR}/task/done.md" ]
  [ -f "${TMPDIR}/nt/task/done.md" ]
}

@test "inverts the filter with --no-match" {
  task foo.md OPENED 50
  task bar.md OPENED 50

  run -0 "${NT}" task remove --all --yes --quiet --no-match -- foo
  [ -f "${NT_DIR}/task/foo.md" ]
  [ ! -e "${NT_DIR}/task/bar.md" ]
  [ -f "${TMPDIR}/nt/task/bar.md" ]
}

@test "picks tasks from table rows with fzf" {
  fake_fzf
  task a.md OPENED 50
  task b.md OPENED 70

  run -0 env PATH="${BIN_DIR}:${PATH}" \
    FZF_ARGS_LOG="${TMP_DIR}/fzf_args" \
    FZF_INPUT_LOG="${TMP_DIR}/fzf_input" \
    FZF_PICK="b.md" \
    "${NT}" task remove --yes --quiet
  [ -f "${NT_DIR}/task/a.md" ]
  [ ! -e "${NT_DIR}/task/b.md" ]
  [ -f "${TMPDIR}/nt/task/b.md" ]
  [ "$(sed 's/  */ /g; s/ $//' "${TMP_DIR}/fzf_input")" = "$(printf '%s\n' 'b.md OPENED 70' 'a.md OPENED 50')" ]
  grep -qx -- '--preview' "${TMP_DIR}/fzf_args"
}
