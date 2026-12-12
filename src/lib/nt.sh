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
