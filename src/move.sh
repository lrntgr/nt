## nt move - move or rename note files under NT_DIR

# Select notes through 'nt list' and optional 'fzf'
local output
output="$(nt_select_notes)" || return 1
[[ -z "${output}" ]] && return 0

local -a picked
mapfile -t picked <<<"${output}"

# Resolve paths relative to the targeted root and NT_DIR
local -r notes_dir="$(realpath "$(nt_dir)")"
local -r dir="$(nt_root_dir)"

# Resolve the optional target book
local target_book=""
if [[ -n "${args["--to"]:-}" ]]; then
  target_book="${args["--to"]#@}"
  if [[ -z "${target_book}" ]]; then
    printf 'nt: invalid book name: %s\n' "${args["--to"]}" >&2
    return 1
  fi
fi

local path fullpath newname target target_dir source_name display_target
for path in "${picked[@]}"; do
  fullpath="$(nt_note_path "${path}" "${dir}")" || return 1
  source_name="${fullpath##*/}"
  target_dir="${fullpath%/*}"
  [[ -n "${target_book}" ]] && target_dir="${notes_dir}/${target_book}"
  display_target="$(realpath -m --relative-to="${notes_dir}" "${target_dir}/${source_name}")" || return 1

  # Ask for a new name, defaulting to the current one unless --raw
  if [[ "${args["--raw"]}" == "1" ]]; then
    read -r -e -p "New name for ${display_target}: " newname || continue
  else
    read -r -e -p "New name for ${display_target}: " -i "${source_name}" newname || continue
  fi

  # Empty input is a no-op; relative names resolve next to the current note
  [[ -z "${newname}" ]] && continue
  if [[ "${newname}" == /* ]]; then
    target="${newname}"
  else
    target="${target_dir}/${newname}"
  fi
  [[ "$(realpath -m "${target}")" == "${fullpath}" ]] && continue

  mkdir -p -- "$(dirname "${target}")" || return 1
  mv -- "${fullpath}" "${target}" || return 1
  nt_replay_replace_path "${fullpath}" "$(realpath -m "${target}")" || return 1
done
