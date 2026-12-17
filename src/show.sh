## nt show - show note files under NT_DIR

# Resolve own path so 'nt list' can be invoked with the same options
local -r nt="$(realpath "${BASH_SOURCE[0]}")"

# Forward 'nt list' options
local -a list_args=()
[[ "${args["--no-match"]}" == "1" ]] && list_args+=(--no-match)
[[ "${args["--absolute"]}" == "1" ]] && list_args+=(--absolute)
[[ "${args["--hidden"]}" == "1" ]] && list_args+=(--hidden)
[[ -n "${args["expression"]:-}" ]] && list_args+=(-- "${args["expression"]}")

# Capture output first to preserve 'nt list' exit status
local output
output="$("${nt}" list "${list_args[@]}")" || return 1
[[ -z "${output}" ]] && return 0

local -a listed
mapfile -t listed <<<"${output}"

# Only pick interactively when there is more than one candidate
local -a picked
if [[ "${#listed[@]}" -gt 1 ]] && command -v fzf >/dev/null 2>&1; then
  mapfile -t picked < <(printf '%s\n' "${listed[@]}" | fzf -m)
else
  picked=("${listed[@]}")
fi
[[ "${#picked[@]}" -eq 0 ]] && return 0

# Resolve paths relative to NT_DIR
local -r dir="$(realpath "$(nt_dir)")"

# Prepare visual editor when requested
local -a visual=()
if [[ "${args["--visual"]}" == "1" ]]; then
  local editor="${VISUAL:-${EDITOR:-}}"
  if [[ -z "${editor}" ]]; then
    printf 'nt: --visual requires VISUAL or EDITOR\n' >&2
    return 1
  fi

  read -r -a visual <<<"${editor}"
  case "${visual[0]##*/}" in
  vim | nvim | vi | view) visual+=(-R) ;;
  nano) visual+=(-v) ;;
  micro) visual+=(-readonly) ;;
  emacs) visual+=(--eval '(setq buffer-read-only t)') ;;
  esac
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
  # Use absolute paths as-is, resolve relative ones against NT_DIR
  if [[ "${path}" == /* ]]; then
    fullpath="$(realpath "${path}")" || return 1
  else
    fullpath="$(realpath "${dir}/${path}")" || return 1
  fi

  # Enclose each note with its path as header
  if [[ "${args["--enclose"]}" == "1" ]]; then
    printf '%s\n' "--- ${path} ---"
  fi

  # Use the visual editor when requested, otherwise a renderer
  if [[ "${#visual[@]}" -gt 0 ]]; then
    "${visual[@]}" "${fullpath}"
  elif [[ "${renderer_name}" == "bat" ]]; then
    local -a bat_args=(--style=plain)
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
