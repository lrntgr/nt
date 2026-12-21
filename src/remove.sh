## nt remove - remove note files under NT_DIR

# Select notes through 'nt list' and optional 'fzf'
local output
output="$(nt_select_notes)" || return 1
[[ -z "${output}" ]] && return 0

local -a picked
mapfile -t picked <<<"${output}"

# Resolve paths relative to the targeted root and NT_DIR
local -r notes_dir="$(realpath "$(nt_dir)")"
local -r dir="$(nt_root_dir)"
local -r backup_dir="${TMPDIR:-/tmp}/nt"

local removed=0
local path fullpath rel backup answer
for path in "${picked[@]}"; do
  fullpath="$(nt_note_path "${path}" "${dir}")" || return 1

  # Ask for confirmation unless --yes
  if [[ "${args["--yes"]}" != "1" ]]; then
    read -r -p "Remove ${path}? [y/N] " answer || continue
    case "${answer}" in
    [yY] | [yY][eE][sS]) ;;
    *) continue ;;
    esac
  fi

  # Copy to a temporary location before removing
  rel="$(realpath --relative-to="${notes_dir}" "${fullpath}")" || return 1
  backup="${backup_dir}/${rel}"
  mkdir -p -- "$(dirname "${backup}")" || return 1
  cp -p -- "${fullpath}" "${backup}" || return 1
  rm -- "${fullpath}" || return 1
  nt_replay_replace_path "${fullpath}" "" || return 1
  removed=$((removed + 1))
done

if [[ "${removed}" -gt 0 && "${args["--quiet"]}" != "1" ]]; then
  printf 'Removed notes saved to %s\n' "${backup_dir}"
fi
