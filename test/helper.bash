#!/usr/bin/env bash

bats_require_minimum_version 1.5.0

setup() {
  NT="$(realpath "${BATS_TEST_DIRNAME}/../nt")"
  TMP_DIR="$(realpath "$(mktemp -d)")"
  NT_DIR="${TMP_DIR}/notes"
  BIN_DIR="${TMP_DIR}/bin"
  TMPDIR="${TMP_DIR}/tmp"
  EDITOR_ARGS_LOG="${TMP_DIR}/editor_args"
  mkdir -p "${NT_DIR}" "${BIN_DIR}" "${TMPDIR}"
  export NT_DIR TMPDIR EDITOR_ARGS_LOG
}

teardown() {
  rm -rf "${TMP_DIR}"
}

note() {
  local path="${NT_DIR}/${1}"
  mkdir -p "$(dirname "${path}")"
  printf '%s\n' "${2:-}" >"${path}"
}

run_stdin() {
  local input="${1}"
  shift
  run -0 bash -c 'input="$1"; shift; printf "%s" "$input" | "$@"' _ "${input}" "$@"
}

fake_fzf() {
  cat >"${BIN_DIR}/fzf" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$@" >"${FZF_ARGS_LOG}"
cat >"${FZF_INPUT_LOG}"
grep -F -- "${FZF_PICK}" "${FZF_INPUT_LOG}" || true
EOF
  chmod +x "${BIN_DIR}/fzf"
}

fake_bat() {
  cat >"${BIN_DIR}/bat" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$@" >"${BAT_ARGS_LOG}"
for file; do :; done
cat "${file}"
EOF
  chmod +x "${BIN_DIR}/bat"
}

fake_vim() {
  cat >"${BIN_DIR}/vim" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$@" >"${VISUAL_ARGS_LOG}"
EOF
  chmod +x "${BIN_DIR}/vim"
}

fake_editor() {
  local name="${1:-editor}"
  cat >"${BIN_DIR}/${name}" <<'EOF'
#!/usr/bin/env bash
{
  printf 'CALL'
  for arg in "$@"; do printf ' %s' "${arg}"; done
  printf '\n'
} >>"${EDITOR_ARGS_LOG}"
if [[ $# -gt 0 && -n "${EDITOR_WRITE:-}" ]]; then
  for last; do :; done
  printf '%s\n' "${EDITOR_WRITE}" >>"${last}"
fi
EOF
  chmod +x "${BIN_DIR}/${name}"
}
