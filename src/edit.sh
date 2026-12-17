## nt edit - edit note files under NT_DIR

# Select notes through 'nt list' and optional 'fzf'
local output
output="$(nt_select_notes)" || return 1
[[ -z "${output}" ]] && return 0

local -a picked
mapfile -t picked <<<"${output}"

# Resolve paths relative to the targeted root
local -r dir="$(nt_root_dir)"

# Resolve the editor command
local -a nt_editor=()
nt_editor_init || return 1

local -a paths=()
local path fullpath
for path in "${picked[@]}"; do
  fullpath="$(nt_note_path "${path}" "${dir}")" || return 1
  paths+=("${fullpath}")
done

# Open all notes at once with '--batch', otherwise one at a time
if [[ "${args["--batch"]}" == "1" ]]; then
  "${nt_editor[@]}" "${paths[@]}"
else
  for path in "${paths[@]}"; do
    "${nt_editor[@]}" "${path}"
  done
fi
