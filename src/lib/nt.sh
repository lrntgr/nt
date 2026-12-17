## Resolve the notes root directory (NT_DIR)
nt_dir() {
  # Check if 'NT_DIR' env variable
  if [[ -n "${NT_DIR:-}" ]]; then
    printf '%s\n' "${NT_DIR}"
    return
  fi

  # Walk on parents, looking for a '.nt/' directory
  local dir="${PWD}"
  while :; do
    if [[ -d "${dir}/.nt" ]]; then
      printf '%s\n' "${dir}/.nt"
      return
    fi
    [[ "${dir}" == "/" ]] && break
    dir="$(dirname "${dir}")"
  done

  # Fallback to XDG location (create if if needed)
  local -r fallback="${XDG_DATA_HOME:-${HOME}/.local/share}/nt"
  mkdir -p "${fallback}"
  printf '%s\n' "${fallback}"
}

## Return success if a relative path has a hidden component
nt_is_hidden() {
  local -r path="${1#./}"
  [[ "${path}" == .* || "${path}" == *"/."* ]]
}

## Print file paths under a directory, sorted for humans
## ${1}: file finder command (fd or find)
## ${2}: search root
nt_list_files() {
  local -r finder="${1}"
  local -r root="${2}"
  local -r finder_name="${finder##*/}"

  if [[ "${finder_name}" == "fd" ]]; then
    "${finder}" --type f --no-ignore --hidden . "${root}"
  else
    "${finder}" "${root}" -type f
  fi | sort -V
}

## Select note files with 'nt list' and optional 'fzf -m'
## Common list options are read from the global 'args' array
nt_select_notes() {
  local -r nt="$(realpath "${BASH_SOURCE[0]}")"
  local -a list_args=()
  [[ "${args["--no-match"]}" == "1" ]] && list_args+=(--no-match)
  [[ "${args["--absolute"]}" == "1" ]] && list_args+=(--absolute)
  [[ "${args["--hidden"]}" == "1" ]] && list_args+=(--hidden)
  [[ -n "${args["expression"]:-}" ]] && list_args+=(-- "${args["expression"]}")

  local output
  output="$("${nt}" list "${list_args[@]}")" || return 1
  [[ -z "${output}" ]] && return 0

  local -a listed
  mapfile -t listed <<<"${output}"

  if [[ "${args["--all"]}" != "1" && "${#listed[@]}" -gt 1 ]] && command -v fzf >/dev/null 2>&1; then
    local picked
    picked="$(printf '%s\n' "${listed[@]}" | fzf -m)" || return 0
    printf '%s\n' "${picked}"
  else
    printf '%s\n' "${listed[@]}"
  fi
}

## Print the absolute path of a note listed by 'nt list'
## ${1}: note path from 'nt list'
## ${2}: notes root directory
nt_note_path() {
  local -r path="${1}"
  local -r dir="${2}"
  if [[ "${path}" == /* ]]; then
    realpath "${path}"
  else
    realpath "${dir}/${path}"
  fi
}

## Build the editor command from VISUAL or EDITOR into 'nt_editor'
## ${1}: "1" to add read-only flags
nt_editor_init() {
  local -r mode="${1:-}"
  local -r value="${VISUAL:-${EDITOR:-}}"
  if [[ -z "${value}" ]]; then
    printf 'nt: VISUAL or EDITOR is not set\n' >&2
    return 1
  fi

  nt_editor=()
  read -r -a nt_editor <<<"${value}"
  if [[ "${mode}" == "1" ]]; then
    case "${nt_editor[0]##*/}" in
    vim | nvim | vi | view) nt_editor+=(-R) ;;
    nano) nt_editor+=(-v) ;;
    micro) nt_editor+=(-readonly) ;;
    emacs) nt_editor+=(--eval '(setq buffer-read-only t)') ;;
    esac
  fi
}
