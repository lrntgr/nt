#!/usr/bin/env bats

bats_require_minimum_version 1.5.0

setup() {
  NT="$(realpath "${BATS_TEST_DIRNAME}/../nt")"
  TMP_DIR="$(realpath "$(mktemp -d)")"
  NT_DIR="${TMP_DIR}/notes"
  BIN_DIR="${TMP_DIR}/bin"
  mkdir -p "${NT_DIR}" "${BIN_DIR}"
  export NT_DIR
}

teardown() {
  rm -rf "${TMP_DIR}"
}

note() {
  local path="${NT_DIR}/${1}"
  mkdir -p "$(dirname "${path}")"
  printf '%s\n' "${2}" >"${path}"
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

@test "shows a single note with cat" {
  note a.md "alpha"

  run -0 "${NT}" show --no-bat
  [ "${output}" = "alpha" ]
}

@test "shows all notes with --all" {
  note a.md "alpha"
  note b.md "beta"

  run -0 "${NT}" show --all --no-bat
  [ "${output}" = "$(printf '%s\n' alpha beta)" ]
}

@test "uses bat with plain style and Markdown highlighting by default" {
  fake_bat
  note a.md "alpha"

  run -0 env PATH="${BIN_DIR}:${PATH}" BAT_ARGS_LOG="${TMP_DIR}/bat_args" \
    "${NT}" show --all
  [ "${output}" = "alpha" ]
  grep -qx -- '--style=plain' "${TMP_DIR}/bat_args"
  grep -qx -- '--language' "${TMP_DIR}/bat_args"
  grep -qx -- 'markdown' "${TMP_DIR}/bat_args"
}

@test "forces cat with --no-bat" {
  fake_bat
  note a.md "alpha"

  run -0 env PATH="${BIN_DIR}:${PATH}" BAT_ARGS_LOG="${TMP_DIR}/bat_args" \
    "${NT}" show --all --no-bat
  [ "${output}" = "alpha" ]
  [ ! -e "${TMP_DIR}/bat_args" ]
}

@test "wraps notes with --enclose" {
  note a.md "alpha"
  note b.md "beta"

  run -0 "${NT}" show --all --no-bat --enclose
  [ "${output}" = "$(printf '%s\n' '=== a.md ===' alpha '===' '=== b.md ===' beta '===')" ]
}

@test "picks notes with fzf and shows a preview by default" {
  fake_fzf
  note a.md "alpha"
  note b.md "beta"

  run -0 env PATH="${BIN_DIR}:${PATH}" \
    FZF_ARGS_LOG="${TMP_DIR}/fzf_args" \
    FZF_INPUT_LOG="${TMP_DIR}/fzf_input" \
    FZF_PICK="b.md" \
    "${NT}" show --no-bat
  [ "${output}" = "beta" ]
  grep -qx -- '--preview' "${TMP_DIR}/fzf_args"
  [ "$(cat "${TMP_DIR}/fzf_input")" = "$(printf '%s\n' a.md b.md)" ]
}

@test "disables the fzf preview with --no-preview" {
  fake_fzf
  note a.md "alpha"
  note b.md "beta"

  run -0 env PATH="${BIN_DIR}:${PATH}" \
    FZF_ARGS_LOG="${TMP_DIR}/fzf_args" \
    FZF_INPUT_LOG="${TMP_DIR}/fzf_input" \
    FZF_PICK="a.md" \
    "${NT}" show --no-bat --no-preview
  [ "${output}" = "alpha" ]
  ! grep -qx -- '--preview' "${TMP_DIR}/fzf_args"
}

@test "skips fzf with --all" {
  fake_fzf
  note a.md "alpha"
  note b.md "beta"

  run -0 env PATH="${BIN_DIR}:${PATH}" \
    FZF_ARGS_LOG="${TMP_DIR}/fzf_args" \
    FZF_INPUT_LOG="${TMP_DIR}/fzf_input" \
    "${NT}" show --all --no-bat
  [ "${output}" = "$(printf '%s\n' alpha beta)" ]
  [ ! -e "${TMP_DIR}/fzf_args" ]
}

@test "filters notes with an expression after --" {
  note foo.md "foo"
  note bar.md "bar"

  run -0 "${NT}" show --all --no-bat -- foo
  [ "${output}" = "foo" ]
}

@test "targets a book directory with @book" {
  note book/one.md "book note"
  note root.md "root note"

  run -0 "${NT}" show --all --no-bat @book
  [ "${output}" = "book note" ]
}

@test "inverts the filter with --no-match" {
  note foo.md "foo"
  note bar.md "bar"

  run -0 "${NT}" show --all --no-bat --no-match -- foo
  [ "${output}" = "bar" ]
}

@test "includes hidden notes with --hidden" {
  note a.md "visible"
  note .hidden.md "hidden"

  run -0 "${NT}" show --all --no-bat --hidden -- hidden
  [ "${output}" = "hidden" ]
}

@test "forwards --absolute to enclosed headers" {
  note a.md "alpha"

  run -0 "${NT}" show --all --no-bat --absolute --enclose
  [ "${output}" = "$(printf '%s\n' "=== ${NT_DIR}/a.md ===" alpha '===')" ]
}

@test "shows notes with VISUAL in read-only mode" {
  fake_vim
  note a.md "alpha"

  run -0 env VISUAL="${BIN_DIR}/vim" VISUAL_ARGS_LOG="${TMP_DIR}/visual_args" \
    "${NT}" show --all --visual
  grep -qx -- '-R' "${TMP_DIR}/visual_args"
  grep -qx -- "${NT_DIR}/a.md" "${TMP_DIR}/visual_args"
}

@test "falls back to EDITOR for --visual" {
  fake_vim
  note a.md "alpha"

  run -0 env -u VISUAL EDITOR="${BIN_DIR}/vim" VISUAL_ARGS_LOG="${TMP_DIR}/visual_args" \
    "${NT}" show --all --visual
  grep -qx -- '-R' "${TMP_DIR}/visual_args"
  grep -qx -- "${NT_DIR}/a.md" "${TMP_DIR}/visual_args"
}
