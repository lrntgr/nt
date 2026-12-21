## Print an identifier for the invoking shell environment
## Skips forked bash subshells (e.g. command substitutions) by walking up
## through processes that have not been exec'd yet (PF_FORKNOEXEC)
nt_replay_detect_session() {
  local pid="${PPID}"
  local line parent flags
  local -a fields=()
  while [[ -r "/proc/${pid}/stat" ]]; do
    IFS= read -r line <"/proc/${pid}/stat" || break
    line="${line##*) }"
    read -r -a fields <<<"${line}"
    flags="${fields[6]:-}"
    if [[ "${flags}" =~ ^[0-9]+$ ]] && (((flags & 64) == 0)); then
      break
    fi
    parent="${fields[1]:-}"
    if [[ ! "${parent}" =~ ^[0-9]+$ || "${parent}" -le 1 || "${parent}" == "${pid}" ]]; then
      break
    fi
    pid="${parent}"
  done
  printf '%s\n' "${pid}"
}

# Scope replay state to the invoking shell environment (inherited by nested nt calls)
if [[ -z "${NT_REPLAY_SESSION:-}" ]]; then
  NT_REPLAY_SESSION="$(nt_replay_detect_session)"
  export NT_REPLAY_SESSION
fi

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

## Print the path for a new note under a root directory
## ${1}: note root directory
## ${2}: filename suffix
## remaining arguments: filename words (defaults to a UTC timestamp)
nt_new_note_path() {
  local -r root="${1}"
  local -r suffix="${2}"
  local -r date_prefix="${3:-0}"
  shift 3

  local -a words=("$@")
  local name=""
  if [[ "${#words[@]}" -gt 0 ]]; then
    local IFS=_
    name="${words[*]}"
  fi

  local filename path
  if [[ -z "${name}" ]]; then
    while :; do
      filename="$(date -u +%Y%m%d_%H%M%S)${suffix}"
      path="${root}/${filename}"
      [[ ! -e "${path}" ]] && break
      sleep 1
    done
  elif [[ "${date_prefix}" == "1" ]]; then
    while :; do
      filename="$(date -u +%Y%m%d_%H%M%S)_${name}${suffix}"
      path="${root}/${filename}"
      [[ ! -e "${path}" ]] && break
      sleep 1
    done
  else
    path="${root}/${name}${suffix}"
  fi
  printf '%s\n' "${path}"
}

## Print the @book target from the command expression, if any
nt_expression_book() {
  local -a words=()
  if [[ -n "${args["expression"]:-}" ]]; then
    eval "words=(${args["expression"]})"
  fi
  if [[ "${#words[@]}" -gt 0 && "${words[0]}" == @* ]]; then
    printf '%s\n' "${words[0]}"
  fi
}

## Print the root directory for the current command (book directory if targeted)
nt_root_dir() {
  local -r dir="$(realpath "$(nt_dir)")"
  local book
  book="$(nt_expression_book)"
  if [[ -n "${book}" ]]; then
    printf '%s\n' "${dir}/${book#@}"
  else
    printf '%s\n' "${dir}"
  fi
}

## Print the path of the replay state file for the current shell environment
nt_replay_file() {
  printf '%s\n' "${TMPDIR:-/tmp}/nt-replay-${NT_REPLAY_SESSION:-$PPID}"
}

## Print replay note paths stored for the current shell environment
nt_replay_paths() {
  local -r file="$(nt_replay_file)"
  [[ -f "${file}" ]] || return 0
  local path
  while IFS= read -r path; do
    [[ -n "${path}" ]] || continue
    printf '%s\n' "${path}"
  done <"${file}"
}

## Replace the stored replay paths with absolute note paths
## remaining arguments: absolute note paths
nt_replay_save() {
  [[ $# -gt 0 ]] || return 0
  local -r file="$(nt_replay_file)"
  local -r tmp="${file}.tmp.$$"
  mkdir -p -- "$(dirname "${file}")" || return 1
  printf '%s\n' "$@" >"${tmp}" || return 1
  mv -f -- "${tmp}" "${file}"
}

## Print replay note paths relative to a root directory (or absolute)
## ${1}: root directory
## ${2}: "1" to print absolute paths
nt_replay_output() {
  local -r root="${1}"
  local -r absolute="${2:-0}"
  local path
  while IFS= read -r path; do
    [[ -n "${path}" && -e "${path}" ]] || continue
    if [[ "${absolute}" == "1" ]]; then
      printf '%s\n' "${path}"
    else
      realpath -m --relative-to="${root}" "${path}"
    fi
  done < <(nt_replay_paths)
}

## Replace or remove a stored replay path
## ${1}: old absolute path
## ${2}: new absolute path (empty to remove)
nt_replay_replace_path() {
  local -r old="${1}"
  local -r new="${2:-}"
  local -r file="$(nt_replay_file)"
  [[ -f "${file}" ]] || return 0
  local -r tmp="${file}.tmp.$$"
  local path
  : >"${tmp}" || return 1
  while IFS= read -r path; do
    [[ -n "${path}" ]] || continue
    if [[ "${path}" == "${old}" ]]; then
      [[ -n "${new}" ]] && printf '%s\n' "${new}" >>"${tmp}"
    else
      printf '%s\n' "${path}" >>"${tmp}"
    fi
  done <"${file}"
  mv -f -- "${tmp}" "${file}"
}

## Select note files with 'nt list' and optional 'fzf -m'
## Common list options are read from the global 'args' array
nt_select_notes() {
  local -r nt="$(realpath "${BASH_SOURCE[0]}")"

  if [[ "${args["--replay"]:-}" == "1" ]]; then
    nt_replay_output "$(nt_root_dir)" "${args["--absolute"]:-0}"
    return 0
  fi

  local -a list_args=()
  [[ "${args["--no-match"]}" == "1" ]] && list_args+=(--no-match)
  [[ "${args["--absolute"]}" == "1" ]] && list_args+=(--absolute)
  [[ "${args["--hidden"]}" == "1" ]] && list_args+=(--hidden)
  local -a words=()
  if [[ -n "${args["expression"]:-}" ]]; then
    eval "words=(${args["expression"]})"
  fi
  if [[ "${NT_TASK_SELECT:-}" == "1" && "${#words[@]}" -gt 0 && "${words[0]}" == @* ]]; then
    words=("${words[@]:1}")
  fi
  [[ "${#words[@]}" -gt 0 ]] && list_args+=(-- "${words[@]}")

  local task_table=0
  local -a command_args=()
  if [[ "${NT_TASK_SELECT:-}" == "1" ]]; then
    command_args=(task list)
    [[ "${NT_TASK_CLOSED:-}" == "1" ]] && command_args+=(--closed)
    [[ "${NT_TASK_ONLY_CLOSED:-}" == "1" ]] && command_args+=(--only-closed)
    if [[ "${NT_TASK_NO_TABLE:-}" == "1" ]]; then
      command_args+=(--no-table)
    else
      task_table=1
    fi
  else
    command_args=(list)
  fi
  command_args+=("${list_args[@]}")

  local output
  output="$("${nt}" "${command_args[@]}")" || return 1
  [[ -z "${output}" ]] && return 0

  local -a listed
  mapfile -t listed <<<"${output}"
  if [[ "${task_table}" == "1" ]]; then
    listed=("${listed[@]:1}")
    [[ "${#listed[@]}" -eq 0 ]] && return 0
  fi

  local -a selected=()
  if [[ "${args["--all"]}" != "1" && "${#listed[@]}" -gt 1 ]] && command -v fzf >/dev/null 2>&1; then
    local -a fzf_args=(-m)
    if [[ "${args["--no-preview"]}" != "1" ]]; then
      local -a preview_args=(show --all --no-preview)
      [[ "${args["--absolute"]:-}" == "1" ]] && preview_args+=(--absolute)
      [[ "${args["--hidden"]:-}" == "1" ]] && preview_args+=(--hidden)
      [[ "${args["--enclose"]:-}" == "1" ]] && preview_args+=(--enclose)
      [[ "${args["--no-bat"]:-}" == "1" ]] && preview_args+=(--no-bat)

      local preview path_expr book book_arg placeholder
      printf -v preview '%q ' "${nt}" "${preview_args[@]}" --
      book="$(nt_expression_book)"
      if [[ -n "${book}" ]]; then
        printf -v book_arg '%q ' "${book}"
        preview+="${book_arg}"
      fi
      placeholder='{}'
      [[ "${task_table}" == "1" ]] && placeholder='{1}'
      path_expr="${placeholder}"
      if [[ "${args["--absolute"]}" == "1" ]]; then
        local quoted_dir
        printf -v quoted_dir '%q' "$(nt_root_dir)"
        path_expr="\"\$(realpath --relative-to=${quoted_dir} ${placeholder})\""
      fi
      # Build an fzf preview command calling 'nt show' on the exact selected path
      preview+="\"^\$(printf '%s' "
      preview+="${path_expr}"
      # Anchor the path and escape regex metacharacters with sed, so 'nt list'
      # (which filters with rg/grep) matches only this note and not substrings
      preview+=" | sed 's/[][\\\\.^\$*+?(){|}]/\\\\&/g')\$\""
      preview="NT_TASK_SELECT=0 NT_NO_REPLAY_RECORD=1 ${preview}"
      fzf_args+=(--preview "${preview}")
    fi

    local picked
    picked="$(printf '%s\n' "${listed[@]}" | fzf "${fzf_args[@]}")" || return 0
    [[ -z "${picked}" ]] && return 0
    local -a fzf_selected
    mapfile -t fzf_selected <<<"${picked}"
    if [[ "${task_table}" == "1" ]]; then
      local line selected_path
      for line in "${fzf_selected[@]}"; do
        [[ -z "${line}" ]] && continue
        read -r selected_path _ <<<"${line}"
        [[ -n "${selected_path}" ]] && selected+=("${selected_path}")
      done
    else
      selected=("${fzf_selected[@]}")
    fi
  elif [[ "${task_table}" == "1" ]]; then
    local line selected_path
    for line in "${listed[@]}"; do
      [[ -z "${line}" ]] && continue
      read -r selected_path _ <<<"${line}"
      [[ -n "${selected_path}" ]] && selected+=("${selected_path}")
    done
  else
    selected=("${listed[@]}")
  fi

  [[ "${#selected[@]}" -gt 0 ]] || return 0

  if [[ "${NT_NO_REPLAY_RECORD:-}" != "1" ]]; then
    local -r dir="$(nt_root_dir)"
    local -a replay_paths=()
    local path
    for path in "${selected[@]}"; do
      replay_paths+=("$(nt_note_path "${path}" "${dir}")") || return 1
    done
    nt_replay_save "${replay_paths[@]}" || return 1
  fi

  printf '%s\n' "${selected[@]}"
}

## Delegate to 'nt <command> @task' forwarding common list options
## ${1}: nt command name
## remaining arguments: extra command-specific flags
nt_task_command() {
  local -r command_name="${1}"
  shift
  local -r dir="$(realpath "$(nt_dir)")"
  if [[ ! -d "${dir}" ]]; then
    printf 'nt: notes directory not found: %s\n' "${dir}" >&2
    return 1
  fi
  mkdir -p -- "${dir}/task" || return 1

  local -r nt="$(realpath "${BASH_SOURCE[0]}")"
  local -a command_args=(@task)
  [[ "${args["--no-match"]:-}" == "1" ]] && command_args+=(--no-match)
  [[ "${args["--absolute"]:-}" == "1" ]] && command_args+=(--absolute)
  [[ "${args["--hidden"]:-}" == "1" ]] && command_args+=(--hidden)
  [[ "${args["--replay"]:-}" == "1" ]] && command_args+=(--replay)
  command_args+=("$@")
  if [[ -n "${args["expression"]:-}" ]]; then
    local -a words=()
    eval "words=(${args["expression"]})"
    command_args+=(-- "${words[@]}")
  fi
  "${nt}" "${command_name}" "${command_args[@]}"
}

## Print a file without its leading YAML frontmatter, if present
## ${1}: file path
nt_strip_metadata() {
  awk '
    NR == 1 && $0 == "---" { in_header = 1; next }
    in_header && $0 == "---" { in_header = 0; next }
    !in_header { print }
  ' "${1}"
}

## Validate a task note header, printing errors to stderr
## ${1}: task file path
## ${2}: path to display in errors
nt_task_check_file() {
  local -r file="${1}"
  local -r display="${2:-${1}}"
  local -a lines=()
  mapfile -t lines <"${file}"

  if [[ "${#lines[@]}" -eq 0 || "${lines[0]}" != "---" ]]; then
    printf 'nt: %s: missing YAML header\n' "${display}" >&2
    return 1
  fi

  local i=1 closing=-1
  while [[ "${i}" -lt "${#lines[@]}" ]]; do
    if [[ "${lines[i]}" == "---" ]]; then
      closing="${i}"
      break
    fi
    i=$((i + 1))
  done
  if [[ "${closing}" -eq -1 ]]; then
    printf 'nt: %s: unterminated YAML header\n' "${display}" >&2
    return 1
  fi

  local status="" priority="" line value
  for ((i = 1; i < closing; i++)); do
    line="${lines[i]}"
    value="${line#*:}"
    value="${value#"${value%%[![:space:]]*}"}"
    value="${value%"${value##*[![:space:]]}"}"
    case "${line}" in
    status:*) status="${value}" ;;
    priority:*) priority="${value}" ;;
    esac
  done

  local error=0
  if [[ -z "${status}" ]]; then
    printf 'nt: %s: missing status\n' "${display}" >&2
    error=1
  fi
  if [[ -z "${priority}" ]]; then
    printf 'nt: %s: missing priority\n' "${display}" >&2
    error=1
  fi
  return "${error}"
}

## Add missing task header parts with default values
## ${1}: task file path
nt_task_fix_file() {
  local -r file="${1}"
  local -a lines=()
  mapfile -t lines <"${file}"

  # Prepend the default header when the file has none
  if [[ "${#lines[@]}" -eq 0 || "${lines[0]}" != "---" ]]; then
    local -a out=(--- "status: OPENED" "priority: 50" ---)
    out+=("${lines[@]}")
    printf '%s\n' "${out[@]}" >"${file}" || return 1
    return
  fi

  # Find or add the closing delimiter
  local closing=-1 i=1
  while [[ "${i}" -lt "${#lines[@]}" ]]; do
    if [[ "${lines[i]}" == "---" ]]; then
      closing="${i}"
      break
    fi
    i=$((i + 1))
  done
  if [[ "${closing}" -eq -1 ]]; then
    local insert_at="${#lines[@]}" j=1
    while [[ "${j}" -lt "${#lines[@]}" ]]; do
      if [[ "${lines[j]}" =~ ^[[:space:]]*[A-Za-z0-9_-]+: ]]; then
        insert_at=$((j + 1))
      fi
      j=$((j + 1))
    done
    lines=("${lines[@]:0:insert_at}" "---" "${lines[@]:insert_at}")
    closing="${insert_at}"
  fi

  # Rebuild the header, filling in missing or empty mandatory fields
  local -a out=(---)
  local has_status=0 has_priority=0 line value
  for ((i = 1; i < closing; i++)); do
    line="${lines[i]}"
    value="${line#*:}"
    value="${value#"${value%%[![:space:]]*}"}"
    value="${value%"${value##*[![:space:]]}"}"
    case "${line}" in
    status:*)
      has_status=1
      [[ -z "${value}" ]] && line="status: OPENED"
      ;;
    priority:*)
      has_priority=1
      [[ -z "${value}" ]] && line="priority: 50"
      ;;
    esac
    out+=("${line}")
  done
  [[ "${has_status}" -eq 0 ]] && out+=("status: OPENED")
  [[ "${has_priority}" -eq 0 ]] && out+=("priority: 50")
  out+=(---)
  [[ $((closing + 1)) -lt "${#lines[@]}" ]] && out+=("${lines[@]:closing+1}")
  printf '%s\n' "${out[@]}" >"${file}" || return 1
}

## Set a field in a task note header, adding it if missing
## ${1}: task file path
## ${2}: field name
## ${3}: field value
nt_task_set_field() {
  local -r file="${1}"
  local -r field="${2}"
  local -r value="${3}"
  local -a lines=()
  mapfile -t lines <"${file}"

  if ! nt_task_check_file "${file}" 2>/dev/null; then
    nt_task_fix_file "${file}" || return 1
    mapfile -t lines <"${file}"
  fi

  local closing=-1 i=1
  while [[ "${i}" -lt "${#lines[@]}" ]]; do
    if [[ "${lines[i]}" == "---" ]]; then
      closing="${i}"
      break
    fi
    i=$((i + 1))
  done
  [[ "${closing}" -eq -1 ]] && return 1

  local -a out=(---)
  local found=0 line skip_items=0
  for ((i = 1; i < closing; i++)); do
    line="${lines[i]}"
    if [[ "${skip_items}" -eq 1 && "${line}" =~ ^[[:space:]]*-[[:space:]]+ ]]; then
      continue
    fi
    skip_items=0
    if [[ "${line}" == "${field}:"* ]]; then
      if [[ -z "${value}" ]]; then
        line="${field}:"
      else
        line="${field}: ${value}"
      fi
      found=1
      [[ "${field}" == "tags" ]] && skip_items=1
    fi
    out+=("${line}")
  done
  if [[ "${found}" -eq 0 ]]; then
    if [[ -z "${value}" ]]; then
      out+=("${field}:")
    else
      out+=("${field}: ${value}")
    fi
  fi
  out+=(---)
  [[ $((closing + 1)) -lt "${#lines[@]}" ]] && out+=("${lines[@]:closing+1}")
  printf '%s\n' "${out[@]}" >"${file}" || return 1
}

## Set the status field in a task note header
## ${1}: task file path
## ${2}: new status value
nt_task_set_status() {
  nt_task_set_field "${1}" "status" "${2}"
}

## Print tab-separated status, priority, and tags from a task note header
## ${1}: task file path
nt_task_metadata() {
  awk '
    NR == 1 && $0 == "---" { in_header = 1; next }
    in_header && $0 == "---" { exit }
    in_header && /^tags:/ {
      sub(/^tags:[[:space:]]*/, "")
      sub(/[[:space:]]+$/, "")
      tags = $0
      in_tags = (tags == "")
      next
    }
    in_tags && /^[[:space:]]*-[[:space:]]+/ {
      item = $0
      sub(/^[[:space:]]*-[[:space:]]+/, "", item)
      sub(/[[:space:]]+$/, "", item)
      if (item != "") tags = tags (tags == "" ? "" : ",") item
      next
    }
    in_tags { in_tags = 0 }
    in_header && /^status:/ { sub(/^status:[[:space:]]*/, ""); sub(/[[:space:]]+$/, ""); status = $0 }
    in_header && /^priority:/ { sub(/^priority:[[:space:]]*/, ""); sub(/[[:space:]]+$/, ""); priority = $0 }
    END { print status "\t" priority "\t" tags }
  ' "${1}"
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
