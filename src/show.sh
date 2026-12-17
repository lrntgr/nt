## nt show - show note files under NT_DIR

# Select notes through 'nt list' and optional 'fzf'
local output
output="$(nt_select_notes)" || return 1
[[ -z "${output}" ]] && return 0

local -a picked
mapfile -t picked <<<"${output}"

# Resolve paths relative to NT_DIR
local -r dir="$(realpath "$(nt_dir)")"

# Prepare visual editor when requested
local -a nt_editor=()
if [[ "${args["--visual"]}" == "1" ]]; then
  nt_editor_init 1 || return 1
fi

# Render picked notes
local -r renderer="$(
  if [[ "${args["--no-bat"]}" == "1" ]]; then
    command -v cat
  else
    printf '%s\n' "${deps["renderer"]}"
  fi
)"
[[ -n "${renderer}" ]] || return 1
local -r renderer_name="${renderer##*/}"
local path fullpath
for path in "${picked[@]}"; do
  fullpath="$(nt_note_path "${path}" "${dir}")" || return 1

  # Enclose each note with its path as header
  if [[ "${args["--enclose"]}" == "1" ]]; then
    printf '%s\n' "--- ${path} ---"
  fi

  # Use the visual editor when requested, otherwise a renderer
  if [[ "${#nt_editor[@]}" -gt 0 ]]; then
    "${nt_editor[@]}" "${fullpath}"
  elif [[ "${renderer_name}" == "bat" ]]; then
    # Keep 'bat' decorations off, and highlight Markdown notes
    local -a bat_args=(--style=plain)
    [[ -n "${FZF_PREVIEW_LINES:-}" ]] && bat_args+=(--color=always)
    [[ "${fullpath}" == *.md ]] && bat_args+=(--language markdown)
    "${renderer}" "${bat_args[@]}" "${fullpath}"
  else
    "${renderer}" "${fullpath}"
  fi

  # Close enclosure, ensuring the footer starts on a new line
  if [[ "${args["--enclose"]}" == "1" ]]; then
    if [[ -s "${fullpath}" && -n "$(tail -c 1 "${fullpath}")" ]]; then
      printf '\n'
    fi
    printf '%s\n' "---"
  fi
done
