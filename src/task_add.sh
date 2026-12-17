## nt task new - create and edit a task note under the @task book

# Resolve paths relative to NT_DIR
local -r dir="$(realpath "$(nt_dir)")"
if [[ ! -d "${dir}" ]]; then
  printf 'nt: notes directory not found: %s\n' "${dir}" >&2
  return 1
fi

# Ensure the @task book exists
local -r task_dir="${dir}/task"
mkdir -p -- "${task_dir}" || return 1

# Resolve the editor command before creating the note (unless --no-edit)
local -a nt_editor=()
if [[ "${args["--no-edit"]}" != "1" ]]; then
  nt_editor_init || return 1
fi

# Build the task filename from the given words or a UTC timestamp
local -a words=()
if [[ -n "${args["name"]:-}" ]]; then
  eval "words=(${args["name"]})"
fi

local date_prefix=1
[[ "${args["--no-date"]}" == "1" ]] && date_prefix=0

local path
path="$(nt_new_note_path "${task_dir}" ".md" "${date_prefix}" "${words[@]}")" || return 1

# Create the task if needed, with the default YAML metadata header
touch -- "${path}" || return 1
if [[ ! -s "${path}" ]]; then
  printf '%s\n' \
    '---' \
    'status: OPENED' \
    'priority: 50' \
    'tags:' \
    '---' >"${path}" || return 1
fi

if [[ "${args["--no-edit"]}" != "1" ]]; then
  "${nt_editor[@]}" "${path}"
fi
